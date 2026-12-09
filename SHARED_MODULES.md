# How the shared home-manager modules work

This flake shares config in two ways. `modules/home/` is the home-manager
config that this repo and a work WSL box (whose private flake consumes it as
a flake input) have in common. The desktop layer (`home/` plus `nixos/`) is
shared only inside this repo, between the Hyprland machines. This document
explains where shared code goes, how each flake sources it, how the desktop
layer, themes and Hyprland config fit together, how the Nix module system
composes the pieces, why the setup is built this way, and how the Neovim
layers load.

## Two kinds of sharing

| | Cross-repo | In-repo desktop layer |
| --- | --- | --- |
| Where | `modules/home/` | `home/`, `nixos/` |
| Export | `homeModules` | none |
| Options | `bornedj.*` | `desktop.*` (`home/options.nix`) |
| Shared by | this repo and the work flake | `desktop` and later `framework` |
| Knows about | any machine | Hyprland, monitors, themes |

Rules of thumb: if the work box could want it, it goes in `modules/home/`.
If it needs Hyprland, a monitor name or a wallpaper, it stays in `home/`.
The `desktop.*` options are declared in `home/options.nix`, not in
`modules/home/`, because the cross-repo options have to make sense on every
machine that imports them.

The in-repo layer is split by who owns the fact:

- `home/` is the single user `daniel` and knows nothing about which machine
  it runs on. `home/daniel.nix` is the entry point.
- `nixos/common.nix` is the system-wide config every host gets: locale,
  time zone, pipewire, the user, zsh, Hyprland, fonts, nix settings, gc,
  the unfree list and the hyprlock PAM service.
- `nixos/hosts/<name>/` is machine facts: `configuration.nix` (boot,
  hostname, anything hardware or taste specific), `hardware-configuration.nix`,
  `nvidia.nix` where it applies, and the home-manager side in `home.nix`
  and `monitors.lua`.

### How `mkHost` composes a machine

```
flake.nix
 |
 +- homeModules = import ./modules/home          cross-repo, unchanged
 |
 +- nixosConfigurations
     +- desktop   = mkHost "desktop"             nvidia, 2 monitors
     +- framework = mkHost "framework"           laptop, added later

mkHost name = nixosSystem { modules = [
  ./nixos/common.nix                             shared system
  ./nixos/hosts/${name}                          this machine's system
  home-manager.nixosModules.home-manager
  { home-manager.users.daniel.imports = [
      ./home/daniel.nix                          the one user
      ./nixos/hosts/${name}/home.nix             this machine's user facts
  ]; }
]; }

              desktop                         framework (later)
system   nixos/common.nix                nixos/common.nix
         nixos/hosts/desktop/            nixos/hosts/framework/
user     home/daniel.nix  <--- same file, same programs --->
         nixos/hosts/desktop/home.nix    nixos/hosts/framework/home.nix
           monitors DP-4 + DP-5            monitors eDP-1
           theme.default = "ocean"         another theme.default
           quickshell.gpu = "nvidia"       quickshell.battery.enable
           monitors.lua                    hyprland.laptop.enable
```

### Adding a host

For the `framework` laptop (or any other machine):

1. Add `framework = mkHost "framework";` to `nixosConfigurations` in
   `flake.nix`.
2. Create `nixos/hosts/framework/` with:
   - `default.nix` importing `./configuration.nix`, the hardware file and
     whatever else the machine needs (`nvidia.nix` on the desktop).
   - `configuration.nix`: bootloader, `networking.hostName`, and
     `system.stateVersion`. Opt in to `services.getty.autologinUser` and a
     NOPASSWD `security.sudo.extraRules` entry here if wanted; `common.nix`
     deliberately sets neither. Add machine-only unfree packages to
     `unfreePackages`, which concatenates with the list in `common.nix`.
   - `hardware-configuration.nix` from `nixos-generate-config`.
   - `home.nix` setting the `desktop.*` facts (below), `bornedj.flake.host =
     "framework"`, and imports for host-only programs.
   - `monitors.lua`: `hl.monitor` and workspace rules, reading
     `host_vars.primary` and `host_vars.secondary` rather than literal
     output names.
3. In `home.nix`, set at least:

   ```nix
   desktop = {
     monitors.primary = "eDP-1";
     hyprland = { hostConfig = ./monitors.lua; laptop.enable = true; };
     theme.default = "ocean";            # any name in themes.nix
     quickshell.battery.enable = true;
   };
   ```

   `monitors.secondary` stays null on a one-monitor host, and
   `quickshell.gpu` stays null without an Nvidia GPU.
4. Switch once with `sudo nixos-rebuild switch --flake ~/dotfiles#framework`.
   After that the `update` alias, which builds `.#<bornedj.flake.host>`,
   works.

The same one-time step applies to the existing desktop after the rename
from `daniel` to `desktop`: run `sudo nixos-rebuild switch --flake
~/dotfiles#desktop`, because the installed `update` alias still points at
`#daniel`.

## Where shared code lives

Everything shared is under `modules/home/`, one directory per program:

```
modules/home/
  default.nix          exports { default, options, git, cli, zsh, tmux,
                       scripts, agent-config, nvim }
  options.nix          host facts: bornedj.flake.{dir,host},
                       bornedj.workspace.{reposDir,clipboardCommand}
  git/                 git settings, gh
  cli/                 packages every host wants
  zsh/                 oh-my-zsh, aliases, helper functions
  tmux/                tmux.conf, session binds, the Claude status inject
  scripts/             ~/.local/bin helpers generated from the tmux options
  agent-config/        CLAUDE.md, ORCHESTRATION.md, code-review-doc skill,
                       the Claude Code tmux hooks
  nvim/                the Neovim module, its Lua core and optional layers
```

Rules that keep a module shareable:

- Every module is gated by `bornedj.<program>.enable` (default off), so
  importing `homeModules.default` changes nothing until a host opts in.
- Modules take only `config`, `lib` and `pkgs`. They never read flake
  inputs, so the consumer can pass its own.
- Paths come from `config.home.homeDirectory`,
  `config.home.profileDirectory` or the `bornedj.*` host facts, never from
  a hardcoded user.
- Anything a host may want to change is set with `lib.mkDefault` (the
  oh-my-zsh theme, for example). Hosts override by plain assignment;
  `lib.mkForce` is a last resort.
- Optional features are neutral switches (`bornedj.nvim.java.enable`,
  `bornedj.tmux.claudeStatus.enable`), never a "this is the work machine"
  flag.
- Themes are not shared. They live in the in-repo desktop layer, see
  "Themes" below.
- Nothing in this repo may identify the work environment. Work-only
  content lives in the consumer's own layer directory.

To add something shared: put it in the module for its program (or a new
`modules/home/<name>/default.nix` registered in `modules/home/default.nix`),
enable it in `home/daniel.nix` here, then enable it on the other host once
its lock is bumped. `nix flake check` evaluates every module with every
feature on (`checks.x86_64-linux.homeModules`), away from any host, so a
broken option or Lua interpolation fails here before a consumer sees it.

## How each flake sources it

Here, `flake.nix` exports `homeModules = import ./modules/home;` and passes
`self` to home-manager through `extraSpecialArgs`. `home/daniel.nix` then
does what any consumer does, with `bornedj.flake.host` supplied by the
host's `home.nix`:

```nix
imports = [ self.homeModules.default ... ];
bornedj = {
  flake.dir = "${config.home.homeDirectory}/dotfiles";
  workspace.reposDir = "${config.home.homeDirectory}/github";
  git.enable = true;
  zsh = { enable = true; generationRetention = "5d"; ... };
  nvim = { enable = true; copilot.enable = true; qml.enable = true; ... };
};
```

Desktop-only remainders stay in `home/programs/` (the oh-my-zsh theme and
Hyprland login hook in `zsh.nix`, dotbar in `tmux/`, base16 plus the matugen
palette loader in `nvim/`). The machine's own facts come from
`nixos/hosts/<name>/home.nix`, which `mkHost` adds to the same user.

The work flake adds this repo as an input and imports the same attribute:

```nix
inputs.common = {
  url = "github:bornedj/home-nixos";
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.home-manager.follows = "home-manager";
  inputs.sops-nix.follows = "sops-nix";
};
```

```nix
imports = [ inputs.common.homeModules.default ./work/zsh.nix ... ];
bornedj = {
  nvim = { enable = true; java.enable = true; wsl.enable = true; };
  # ...
};
```

The `follows` lines matter: without them the consumer would evaluate two
nixpkgs trees and the pins could drift apart again. Its work layer
directory holds everything work-specific (git email and hooks, work
aliases and tokens, the Nord tmux theme, the database list, gitlab.vim,
agent-config addenda), expressed as ordinary home-manager definitions that
merge with the shared ones: lists concatenate (`programs.neovim.plugins`,
`home.packages`), `lines` concatenate in `mkOrder` order
(`programs.tmux.extraConfig`, `programs.zsh.initContent`), attrsets merge
(`shellAliases`, `programs.git.settings`).

Day to day on the consumer: iterate against a local checkout with
`nixos-rebuild build --flake .#nixos --override-input common path:<checkout>`,
and after a change lands here run `nix flake update common` and switch.
Drift can only show up as a stale `common` entry in that lock file.

## Themes

A theme is a pair of wallpapers. The primary image goes on the primary
monitor, seeds the matugen palette and is the only image on a one-monitor
host. The optional secondary image goes on the second monitor. A theme
without a secondary shows its primary everywhere.

Themes are defined in `home/programs/theme/themes.nix`:

```nix
ocean = {
  primary = ./wallpapers/vagabond-water.jpg;
  secondary = ./wallpapers/zoro-luffy-ocean.jpg;
  sourceColorIndex = 1;   # which dominant colour of the primary seeds matugen
};
```

To add one, drop the images in `home/programs/theme/wallpapers/` and add an
entry. It then shows up in `theme-switch list`, the picker and the
`desktop.theme.default` enum with no other change.

Matugen does not run at build time. `theme-switch` runs it on demand and has
it write each template straight to its final location, so a switch needs no
rebuild:

| Subcommand | Does |
| --- | --- |
| `list` | theme names |
| `current` | the theme in effect |
| `apply <name> [--no-reload]` | save the choice, render templates, write `hyprpaper.conf`, reload |
| `reapply [--no-reload]` | re-render the saved theme |
| `colors` | print the current palette |

`SUPER + W` opens the Quickshell thumbnail picker, which calls
`theme-switch apply`. The choice is stored in
`~/.local/state/theme/current`. Every home-manager switch runs
`theme-switch reapply --no-reload` as an activation step, so a rebuild
picks up template changes without reverting the chosen theme. With no saved
choice, or one naming a theme that was removed, it falls back to
`desktop.theme.default`. The reload step re-signals tmux, nvim, ghostty and
Hyprland, and skips any that are not running; Quickshell watches its colour
file.

The monitor names `theme-switch` needs come from `desktop.monitors` through
a generated `~/.config/theme/host.json`; the manifest is
`~/.config/theme/themes.json`.

### Adding a themed program

Add an entry to `desktop.theme.templates` from the program's module:

```nix
desktop.theme.templates.hyprlock = {
  input = ./templates/hyprlock-colors.conf;
  output = "~/.config/hypr/hyprlock-colors.conf";
};
```

The `output` has to start with `~/` and point at a real, writable
directory; matugen writes there directly. `theme/default.nix` collects every
entry into `~/.config/matugen/config.toml` and the list of files
`theme-switch` clears before writing. The program then has to read that
file, and `theme-switch` needs a reload step if it should update live.

## Hyprland config

Hyprland loads `~/.config/hypr/hyprland.lua`, which requires modules from
`~/.config/hypr/modules/`.

- Shared, in `home/programs/hyprland/`: `hyprland.lua`, and
  `modules/vars.lua` (programs, main mod, workspace names), `binds.lua`,
  `rules.lua` (class to workspace), `autostart.lua` and `laptop.lua`
  (touchpad, swipe, brightness keys; loaded when `hyprland.laptop.enable`).
- Per host: `nixos/hosts/<name>/monitors.lua`, deployed as `modules/host.lua`
  through `desktop.hyprland.hostConfig`. It holds the `hl.monitor` calls,
  workspace-to-monitor rules and any window pin.
- Generated: `modules/host-vars.lua` exposes `primary`, `secondary`,
  `cursor_monitor` and `laptop` from the `desktop.*` options, so monitor
  names have one source shared by Lua and `theme-switch`.
  `modules/colors.lua` is a matugen output.
- Generated: `modules/session.lua`. Home-manager adds an `exec-once` line to
  `hyprland.conf` that imports the environment and starts
  `hyprland-session.target`, but Hyprland reads `hyprland.lua` instead, so
  that line never runs. `session.lua` runs the same commands on
  `hyprland.start`, which is what lets hyprpaper and hypridle (both bound to
  the target) start, and stops the target on shutdown.

## Lock screen

`programs.hyprlock` and `services.hypridle` live in `home/programs/hyprlock/`.
`SUPER + SHIFT + Escape` locks. hypridle locks after 10 minutes idle, turns
the screens off after 15, and locks before suspend. The lock screen takes
its palette from a matugen template, with built-in defaults for when that
file does not exist yet. `security.pam.services.hyprlock` in
`nixos/common.nix` is required; without it hyprlock cannot authenticate and
the session cannot be unlocked.

## Known cost of runtime theming

The matugen outputs are real files that `theme-switch` writes, not links
owned by home-manager. Rolling back to a generation from before runtime
theming therefore fails to link those files, because home-manager does not
overwrite real files it does not own. Remove the generated files by hand
first: `~/.config/ghostty/themes/musashi`, `~/.config/nvim/lua/matugen.lua`,
`~/.config/tmux/tmux-colors.conf`, `~/.config/hypr/modules/colors.lua` and
`~/.config/hypr/hyprlock-colors.conf`. Going forward is safe, since
activation removes leftover store symlinks before matugen writes.

## How the module system ties it together

### The layers, outside in

1. **The flake** (`flake.nix`) declares inputs (nixpkgs, home-manager,
   sops-nix, ...) and outputs. Two outputs matter here:
   `nixosConfigurations.<name>`, a whole machine, built by `mkHost` with
   `nixpkgs.lib.nixosSystem` from a list of NixOS modules; and
   `homeModules`, which is `import ./modules/home`, an attrset of
   home-manager modules other flakes can import.
2. **NixOS** evaluates `nixos/common.nix`, `nixos/hosts/<name>` and
   `home-manager.nixosModules.home-manager`. That module adds the
   `home-manager.users.<name>` option, and setting
   `home-manager.users.daniel.imports = [ ./home/daniel.nix
   ./nixos/hosts/<name>/home.nix ]` starts a second, nested module
   evaluation for the user.
3. **home-manager** evaluates `home/daniel.nix` and everything it imports,
   including `self.homeModules.default`. `extraSpecialArgs = { inherit
   inputs self; }` is what makes `self` and `inputs` available as module
   arguments there.
4. **The consumer flake** does the same as step 3, importing
   `inputs.common.homeModules.default` instead of
   `self.homeModules.default`.

### What a module is

A module is a function that takes `{ config, lib, pkgs, ... }` and returns
up to three attributes:

```nix
{ config, lib, ... }:
{
  imports = [ ... ];              # more modules to pull in
  options.bornedj.zsh = { ... };  # the schema: names, types, defaults
  config = { ... };               # values, for any option of any module
}
```

The module system collects every module reachable through `imports`,
merges their `options` into one schema and their `config` into one value
tree, and checks each value against its declared type. The `config`
argument a module receives is that single merged result, not the module's
own piece of it, which is why the zsh module can read
`config.bornedj.flake.dir` even though `home/daniel.nix` set it. Nix is
lazy, so this self-reference works as long as no value depends on itself.

This shape is a convention, not a language feature. Nix is dynamically
typed and has no typeclasses or interfaces; a module is an ordinary
function or attrset. `lib.evalModules` (in nixpkgs' `lib/modules.nix`)
enforces the convention at evaluation time:

- It accepts a module as a path, an attrset or a function. For a function
  calls it with the full set of module arguments (`config`, `lib`,
  `options`, plus anything from `specialArgs`), and uses
  `builtins.functionArgs` to look up any other declared name, such as
  `pkgs`, in `_module.args`. Every named parameter is therefore supplied,
  and the `...` is what lets a module accept the ones it does not name.
- It checks the returned attrset's keys. When a module has an `options`
  or `config` key, only those, `imports` and a few internal keys such as
  `_file` and `disabledModules` are allowed, and any other key is an
  error. A module with neither is treated as all `config`, which is why
  host files like `home/daniel.nix` can set `programs.zsh...` at the top
  level.
- Option types (`lib.types.str`, `listOf`, `submodule`, ...) are a type
  system written in Nix itself: each type is an attrset with a `check`
  function and a `merge` function, run when values are merged. A wrong
  value is an evaluation error with the option path in it, not a
  compile-time error.

The closest analogy is duck typing against a documented protocol.

### How the `bornedj.*` tree is built

Options exist as soon as a module declares them; there is no central
registry. `bornedj` is this repo's namespace, so every shared option reads
`config.bornedj.<program>.<option>`, next to home-manager's own options
(`config.programs.zsh`, `config.home.packages`) in the same tree.

- `modules/home/options.nix` declares the host facts every program needs:
  `bornedj.flake.{dir,host}` and
  `bornedj.workspace.{reposDir,clipboardCommand}`.
- Each program module declares its own subtree, for example
  `options.bornedj.zsh = { enable; generationRetention; secretsFile; }`.
- `modules/home/default.nix` exports each module on its own
  (`homeModules.zsh`, ...) and `default`, which imports them all.

A module that reads the host facts imports `../options.nix` itself
(today only zsh does), so every `homeModules.<program>` also works on its
own; imports are deduplicated by path, so the repeat in `default` is
harmless. Inside a module the usual idiom is
`cfg = config.bornedj.zsh;` in a `let`, and the body reads `cfg.enable`.

### The `lib.mk*` functions

Declaring options:

- `mkOption { type; default; description; }` declares one option. The
  type decides how several definitions merge: `str` allows one (two
  different values are an error), `lines` concatenates with newlines (the
  shared `CLAUDE.md` plus a host section), `listOf` concatenates, `attrsOf`
  merges keys, `nullOr str` allows `null` as "not set" (`extract_secret`
  only exists when `zsh.secretsFile` is set), and `submodule` is a nested
  option set (each entry of `tmux.sessions`).
- `mkEnableOption "..."` is a boolean option defaulting to `false`. Every
  program's `enable` uses it, so importing the modules changes nothing
  until a host opts in.

Setting values conditionally:

- `mkIf cond { ... }` applies a block only when `cond` holds. Every
  module's body is `config = lib.mkIf cfg.enable { ... }`. A plain `if`
  would not work here: it forces `cfg.enable` while the module system is
  still collecting definitions and recurses forever. `mkIf` is deferred.
- `mkMerge [ a b ]` combines several blocks, typically unconditional and
  `mkIf` parts. The nvim module is a `mkMerge` of the core and one `mkIf`
  block per layer.

Priorities, when two modules set the same single-valued option (lower
number wins):

- A plain assignment is priority 100.
- `mkDefault x` is 1000. The shared zsh module sets
  `oh-my-zsh.theme = lib.mkDefault "cloud"` and `home/programs/zsh.nix`
  sets `"fwalch"`, which wins with no special syntax. Shared modules use
  it for anything a host is expected to change.
- `mkForce x` is 50, for overriding another module's plain assignment. It
  is a last resort; nothing here needs it.
- An option's `default` is 1500. Any definition replaces it rather than
  merging with it, which is why the agent-config module sets the shared
  `CLAUDE.md` in `config` with `mkBefore` instead of as the option
  default: a default would disappear as soon as a host appended a
  section.

Ordering, for types that concatenate (`lines`, lists): `mkOrder n x` puts
a definition at position `n`, lower first, plain definitions at 1000.
`mkBefore` is `mkOrder 500` and `mkAfter` is `mkOrder 1500`. That is how
init files are assembled from several modules in a known order:

| Option                       | Order | Content                         |
| ---------------------------- | ----- | ------------------------------- |
| `programs.neovim.initLua`    | 200   | home-manager's preamble         |
|                              | 300   | `options.lua`                   |
|                              | 350   | copilot globals                 |
|                              | 400   | host colours                    |
| `programs.zsh.initContent`   | 800   | oh-my-zsh (home-manager)        |
|                              | 900   | vi mode, after `bindkey -e`     |
| `programs.tmux.extraConfig`  | 900   | shared `tmux.conf`              |
|                              | 1000  | host theme, dotbar              |
|                              | 1900  | Claude status inject            |
|                              | 2000  | continuum                       |

The obsidian vaults use `mkBefore` so `personal` stays first and other
hosts' vaults append after it.

### Putting it together

A shared module defines what every host gets, gated by `mkEnableOption`
and soft-set with `mkDefault` where hosts differ. A host turns features on
and adds its own definitions to the same options. The module system
merges them by type: lists and lines concatenate in `mkOrder` order,
attrsets such as `shellAliases` and `programs.git.settings` merge per key,
and single values follow priority. A host's own layer is nothing more
than ordinary definitions on those same options.

## Is this idiomatic?

Yes. Exporting modules from a flake and consuming them as an input is how
the ecosystem itself composes: nixpkgs, home-manager, sops-nix, nixos-wsl
and nix-community projects all expose `nixosModules.*` /
`homeModules.*` this way, and `homeModules` is the output name `nix flake
check` recognises. Gating with `mkEnableOption` and letting the module
system merge host definitions on top is the intended composition model;
it replaces copy-and-edit with "define once, enable per host".

Two parts are conventions rather than ecosystem standards:

- The `bornedj.*` option namespace. Personal flakes commonly pick a short
  namespace for their own options; the name is arbitrary.
- Packaging the Neovim config as a vim plugin (`buildVimPlugin` of a
  directory with `plugin/`, `lua/`, `after/`). This is what nixvim and
  most larger Nix Neovim setups end up doing, because it lets Nix decide
  which Lua lands on the runtimepath instead of splicing Lua into strings.

## Alternatives that were considered

- **One flake per program.** Rejected: every flake carries its own lock and
  nixpkgs pin, so the drift moves into the locks instead of going away.
- **A third, shared-only repo.** Possible, and it would spare the consumer
  from seeing the Hyprland and quickshell inputs. Rejected because flake
  inputs are lazy: the consumer copies their lock entries but never
  fetches them, and one repo fewer is simpler. If fetch cost ever matters
  the modules directory can move without changing the consumer.
- **Copying files between repos** (the previous state). Rejected: that is
  what produced the drift.
- **One source repo per program, pulled in as `flake = false` inputs.**
  Each config (nvim, tmux, git) lives in its own plain repo, and the
  hosts fetch it as a pinned input and link or read it:

  ```nix
  inputs.nvim-config = {
    url = "github:bornedj/nvim-config";
    flake = false;
  };

  xdg.configFile."nvim".source = inputs.nvim-config;
  programs.tmux.extraConfig =
    builtins.readFile "${inputs.tmux-config}/tmux.conf";
  ```

  The input is an attrset of metadata (`outPath`, `rev`, `narHash`, ...)
  whose `outPath` is the repo copied into the store; the tree is reached
  through paths (`builtins.readFile`, `builtins.readDir`, `import`), and
  because inputs are fetched before evaluation this is not
  import-from-derivation. The pattern is common for unpackaged plugin
  sources and for configs that must also work on machines without Nix.

  Its strength is that each config stays usable without Nix and has its
  own history. Rejected here because:

  - Raw files do not merge. A linked `~/.config/nvim` is all or nothing,
    so a host's additions (plugins, servers, aliases, tmux lines, vaults,
    instruction sections) would become copied files or runtime hostname
    checks, the work-machine flag rejected below.
  - The Lua and the plugins and servers it needs would be declared in
    different repos, the same split that caused the drift. Giving each
    repo its own flake and module to fix that turns it into one flake per
    program; fetching plugins at runtime with lazy.nvim or mason gives up
    reproducibility.
  - Values Nix computes (store paths for jdtls and qmlls, Lua library
    stubs, secret file paths) have no place in a static repo, so a
    generated module would still be needed on the Nix side.
  - Every repo is another lock entry to bump and another place to review,
    and changes that span programs (the Claude status indicator touches
    tmux, scripts and agent-config) need coordinated commits.

  The two combine if a non-Nix machine ever needs the Neovim config: move
  `modules/home/nvim/core` into its own repo and set
  `src = inputs.nvim-core` in place of `./core`. The module, layers,
  generated Lua and host merging stay as they are.
- **Shared Nix functions instead of modules.** Functions return values; they
  do not merge. The module system is what lets a host add a plugin, an
  alias or a tmux line without touching the shared definition.
- **A `profile = "work"` style flag.** Rejected in favour of neutral
  feature switches, so the public repo never encodes what the other host
  is.
- **Keeping Lua in `initLua` strings with Nix interpolation.** Rejected:
  string splicing hides load order, makes secrets end up in Lua source,
  and ties config to the plugin list. Runtimepath layers pair each piece
  of Lua with the package that installs it, and Nix-computed values travel
  through one generated Lua module (`lua/bornedj/generated.lua`, and a
  generated secrets module on the work side, which holds only file paths).
- **`mkForce` from the host.** Kept as a last resort; `mkDefault` in the
  shared module is used wherever a host is expected to differ.

## How the Neovim layers load

The config is split into packages that home-manager links into
`~/.local/share/nvim/site/pack/hm/start/`:

- `bornedj-nvim`: the core layer (`modules/home/nvim/core/`).
- `bornedj-generated`: `lua/bornedj/generated.lua`, written by Nix with
  `lib.generators.toLua`: `lua_libraries`, `obsidian_workspaces`, and the
  `jdtls_cmd` / `qmlls_cmd` store paths when those layers are on.
- `bornedj-copilot`, `bornedj-java`, `bornedj-qml`, `bornedj-wsl`: optional
  layers (`modules/home/nvim/layers/<name>/`). Each is added together with
  its plugins and packages under `lib.mkIf cfg.<name>.enable`, so the Lua
  for a feature is only on the runtimepath when its dependencies are.
- Host layers: this repo's `home/programs/nvim/` (base16 plus the matugen
  palette loader), the work flake's own nvim layer (gitlab.vim, onenord,
  the database list).

Startup then runs in this order:

1. **`init.lua`**, assembled by home-manager from `programs.neovim.initLua`
   pieces in `mkOrder` order: home-manager's own preamble at 200, the
   shared `options.lua` at 300 (sets `mapleader` and `vim.opt`), the
   copilot globals at 350 when that layer is on, the host's colour script
   at 400. Nothing else goes through `initLua`; no plugin `config` strings
   are used. The copilot globals are here because copilot.vim reads
   `copilot_no_tab_map` while its own `plugin/` file is sourced, and
   `init.lua` is the only stage guaranteed to run before every `plugin/`
   file.

   Colours run here, before any plugin, on purpose: `:colorscheme` clears
   every highlight group, and obsidian.nvim defines its groups only once
   during `setup()`. Running the colourscheme from `after/plugin` wiped
   them. From `init.lua` the colourscheme is in place before any `setup()`
   runs. `require('base16-colorscheme')` and `require('onenord')` resolve
   at this point because Neovim's loader searches start packages before
   `packloadall`.
2. **`plugin/` files** of every start package. The core layer has one
   such file, `plugin/bornedj.lua`, which `require`s the `bornedj.*`
   modules from a list:

   `remap, fugitive, telescope, harpoon, comment, treesitter, trouble,
   devicons, which-key, claude-code, undotree, obsidian, dadbod, lsp, cmp`

   The list order carries no meaning: no module depends on another having
   run. `lsp.lua` sets the cmp capabilities and enables the servers in the
   same file, and servers only start on `FileType`, after startup, so `lsp`
   and `cmp` can come in either order. This is the classic `init.lua` full
   of `require` lines, moved into a plugin file so it runs after
   `init.lua`. Each `require` is wrapped in `xpcall` with a traceback, so
   one failing module (obsidian without its vault directories, say) is
   reported without stopping the rest.

   Optional layers also use `plugin/` files for things that must run at
   this stage: `bornedj-java.lua` adds the `LspAttach` autocmd that attaches
   the buffer-local DAP maps for `jdtls` clients and calls
   `vim.lsp.enable 'jdtls'`; `bornedj-qml.lua` enables `qmlls`;
   `bornedj-wsl.lua` defines the Windows maps (`<leader>gB` for git-bash,
   because telescope owns `<leader>gb`); `bornedj-copilot.lua` maps insert
   `<C-y>` to accept a suggestion. nvim-cmp wraps whatever `<C-y>` map
   exists on the first `InsertEnter` and falls back to it when the
   completion menu is closed, so that map only has to exist by the end of
   startup.
3. **`lsp/<server>.lua` and `after/lsp/<server>.lua`** are read lazily when
   a server is enabled. nvim-lspconfig ships the stock definitions in
   `lsp/`; our per-server settings live in `after/lsp/` (eslint,
   rust_analyzer, lua_ls, emmet_ls, hls, and jdtls / qmlls in their
   layers) because `after/` directories are merged after every `lsp/` on
   the runtimepath, so nvim-lspconfig's values never override ours.
   `lua_ls` reads `generated.lua_libraries`; `jdtls` reads
   `generated.jdtls_cmd` and uses `root_markers` (`pom.xml`, `mvnw`,
   `gradlew`, `.git`).
4. **`after/plugin/` files**, which run after every `plugin/` file. The
   shared layers have none; this stage is for overriding something another
   plugin's `plugin/` file set up. A host layer may use it, as the work
   layer does for its gitlab.vim setup.

`after/queries/markdown/*.scm` in the core layer extend the stock markdown
queries (`; extends`), which the old `initLua` setup never put on the
runtimepath.

The obsidian vault list is built the same way as everything else: the
module defines `personal` and `daily_notes` with `lib.mkBefore`, the work
host appends its vaults, and `personal` stays the default workspace.
