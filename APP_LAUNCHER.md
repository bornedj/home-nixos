# Application launcher

`SUPER + R` runs `hyprlauncher` today (`vars.menu` in
`home/programs/hyprland/modules/vars.lua`). The goal is a fuzzy launcher
built into the Quickshell bar so it picks up the matugen palette like the
theme picker does. This covers where applications come from, a Quickshell
plus fzf design, and a Haskell or Rust matcher in place of fzf.

## Where applications come from

A launcher lists the `.desktop` files of the
[desktop entry spec](https://specifications.freedesktop.org/desktop-entry-spec/latest/).
They live in the `applications/` subdirectory of every XDG data directory:

1. `$XDG_DATA_HOME/applications`, which defaults to
   `~/.local/share/applications`. Entries created by hand and by programs
   at run time; Steam writes a `.desktop` file here for every game shortcut.
2. Each entry of `$XDG_DATA_DIRS`, with `/applications` appended. On this
   NixOS setup that is, in order:
   - `~/.nix-profile/share` and `~/.local/state/nix/profile/share`
     (`nix profile install`)
   - `/etc/profiles/per-user/daniel/share`, where home-manager's packages
     land because the flake sets `useUserPackages`
   - `/nix/var/nix/profiles/default/share`
   - `/run/current-system/sw/share`, for `environment.systemPackages`
   - `/var/lib/flatpak/exports/share` and its `~/.local/share/flatpak`
     counterpart, if flatpak is ever enabled

   Run `echo $XDG_DATA_DIRS | tr : '\n'` in a Hyprland terminal for the
   real list; it varies with what the system enables.

The rules a launcher has to follow:

- An entry's ID is its path relative to the `applications/` directory,
  with `/` replaced by `-`. The first directory in the order above that
  has an ID wins, which is how a file in `~/.local/share/applications`
  overrides a packaged one.
- Skip entries with `Hidden=true` (deleted by the user), `NoDisplay=true`
  (helpers that should not show up), or a `Type` other than `Application`.
- `Exec` contains field codes (`%f`, `%U`, ...) that a launcher with no
  file to open drops.
- `Terminal=true` entries have to run inside a terminal (`ghostty -e`).
- `Icon` is either an absolute path or a theme icon name looked up in the
  icon theme.
- Names, comments and keywords come in localised variants
  (`Name[de]=...`).

## The Quickshell approach

Quickshell already implements all of the above. The `DesktopEntries`
singleton (in the `Quickshell` module) scans the directories in that order,
applies the ID and override rules, drops `Hidden`/`NoDisplay` entries,
watches the directories for changes, and exposes each entry with `name`,
`genericName`, `comment`, `keywords`, `categories`, `icon`, `command`,
`runInTerminal` and `actions` (the right-click actions, such as "New
Private Window"). `Quickshell.iconPath(entry.icon)` resolves the icon for
an `IconImage`. So a launcher written in QML does not read any directory
itself; what is left is ranking and the UI.

The shape mirrors `components/ThemePicker.qml`:

- An `IpcHandler { target: "launcher" }` with a `toggle()` function, and
  `vars.menu` changed to `qs ipc call launcher toggle`.
- A `PanelWindow` on the `Overlay` layer with exclusive keyboard focus, a
  `TextField` for the query and a `ListView` of results, colored from
  `Colors.md3`.
- Up/down to move, Enter to launch, Escape to close.

### Ranking with fzf

fzf is interactive by default, but `--filter` makes it a plain ranking
command: it reads candidates on stdin, prints the matches best first and
exits. Each candidate is one tab-separated line, and `--nth` limits
matching to the searchable fields so the ID never matches:

```sh
printf '%s\t%s\t%s\t%s\n' "$id" "$name" "$genericName" "$keywords" \
  | fzf --filter "$query" --delimiter '\t' --nth '2..' \
  | cut -f1
```

In QML, a `Process` runs that for each change of the query: the candidate
list is built once from `DesktopEntries.applications`, written to the
process on stdin (`stdinEnabled: true`), and a `StdioCollector` gathers the
ranked IDs, which map back to entries through `DesktopEntries.byId()`. fzf
exits 1 when nothing matches, which means an empty list, not an error. With
the few hundred entries a desktop has, a run takes a few milliseconds, so
running it per keystroke is fine.

### Launching

`entry.execute()` starts the command detached from Quickshell, but it
ignores `Terminal=true` and leaves the process in Quickshell's cgroup.
Launching through Hyprland makes the application a child of the compositor
instead, the same way the bar's restart and shutdown buttons already run
their commands. With the Lua config, dispatch takes Lua, so the command is
quoted into an `hl.exec_cmd` call:

```qml
const argv = entry.runInTerminal
    ? ["ghostty", "-e", ...entry.command]
    : entry.command;
const shell = argv.map(a => `'${a.replace(/'/g, `'\\''`)}'`).join(" ");
Hyprland.dispatch(`hl.exec_cmd(${JSON.stringify(shell)})`);
```

`systemd-run --user --scope -- <argv>` is the alternative if each
application should get its own scope, which makes
`systemctl --user status` and per-app resource limits usable.

### Tradeoffs

- Everything stays in QML plus one package (`fzf`), and the directory
  handling comes from Quickshell.
- fzf's scoring is well tuned for typing a few letters of a name.
- fzf has no memory: the app launched ten times a day ranks the same as one
  never used. Usage-based ordering ("frecency") would have to be bolted on
  in QML, by keeping launch counts in a JSON file and re-sorting fzf's
  output, which blurs fzf's ranking.
- One process per keystroke; cheap, but a long-running matcher avoids it.

## A Haskell or Rust matcher

A compiled matcher replaces fzf and is the natural place for frecency. Two
shapes are possible.

**A sidecar for the Quickshell UI (recommended).** Quickshell keeps the
window, the theming and `DesktopEntries`; the program only ranks. It runs
for as long as the launcher is open (or for the life of the shell) and
talks newline-delimited JSON over stdin and stdout:

```
-> {"query": "fi"}
<- {"results": ["firefox.desktop", "org.gnome.FileRoller.desktop"]}
-> {"launched": "firefox.desktop"}
```

On the QML side that is one `Process` with `stdinEnabled: true`, `write()`
for each query and a `SplitParser` on stdout that parses each line. The
program keeps the index in memory, so there is no per-keystroke process,
and it stores launch counts and timestamps in
`~/.local/state/launcher/history.json` to boost frequent and recent
applications. It can read the `.desktop` files itself, or Quickshell can
send it the candidate list once at start-up, which keeps a single
definition of which entries exist.

**A standalone launcher.** The program draws its own layer-shell window as
well. That is a much larger project (Wayland layer shell, text input, icon
lookup, rendering) and it loses the shared theming: it would have to read
`colors.json` and re-implement what `Colors.qml` gives for free. Only worth
it if the launcher should work without Quickshell.

### Rust

- [`freedesktop-desktop-entry`](https://crates.io/crates/freedesktop-desktop-entry)
  walks the XDG directories in order, applies the ID rules and handles
  localised keys.
- [`nucleo-matcher`](https://crates.io/crates/nucleo-matcher), the matcher
  from the Helix editor, uses fzf's scoring and is fast enough to re-rank
  thousands of entries per keystroke.
- `serde` and `serde_json` for the protocol and the history file.

Packaged in-repo, for example under `home/programs/launcher/`:

```nix
pkgs.rustPlatform.buildRustPackage {
  pname = "launcher";
  version = "0.1.0";
  src = ./.;
  cargoLock.lockFile = ./Cargo.lock;
}
```

### Haskell

- No maintained `.desktop` parser exists on Hackage, so the program either
  takes the candidates from Quickshell (the simpler option) or parses the
  INI format itself with `megaparsec` and walks the directories with
  `directory`.
- [`fuzzyfind`](https://hackage.haskell.org/package/fuzzyfind) does
  fzf-style scored matching.
- `aeson` for the protocol and history, `text` throughout.

Packaged with `pkgs.haskellPackages.callCabal2nix "launcher" ./. { }`, or
`pkgs.writers.writeHaskellBin` while it is a single file.

### Rust or Haskell

Rust has libraries for both halves of the problem, so the program is
mostly glue, and a release build starts instantly with no runtime. Haskell
fits the ranking itself well (a pure function from query, entries and
history to an ordered list is easy to test), but the `.desktop` handling
has to be written or delegated to Quickshell, and the GHC closure is larger.
Either way the Nix wiring is the same: the package's store path goes into a
generated QML file, the way `HostConfig.qml` is generated today, so the
`Process` calls an exact binary rather than relying on `PATH`.

## Suggested order

1. Build the QML launcher on `DesktopEntries` with fzf ranking and switch
   `vars.menu` to it. This alone replaces `hyprlauncher`.
2. If the ranking without usage history gets annoying, replace the fzf
   `Process` with the sidecar. The QML side changes in one place, since
   both return a list of entry IDs.

## Style

Thinking 3x3 grid of application icons if they have them (ghostty for shell
stuff). Input box that shows substring entered. Filter like fzf, substring
character order matters, but can be dispersed through the application name.

