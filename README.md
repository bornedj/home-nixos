# Hyprland with quickshell on nix, btw

This flake is my home setup for hyprland on nixos

## built with

- Hyprland - compositor
- QuickShell - for components
- Matugen - dynamic theming from images

## Layout

```
flake.nix          mkHost builds each machine from the pieces below
modules/home/      cross-repo home-manager modules (homeModules, bornedj.*)
home/              the user daniel, machine-agnostic (desktop.* options)
nixos/common.nix   system config every host shares
nixos/hosts/<n>/   one machine: system, hardware, home.nix, monitors.lua
```

There are two kinds of sharing. `modules/home/` is exported as
`homeModules` and consumed by another flake (a work machine); everything
under it is gated behind `bornedj.<program>.enable`. The desktop layer
(`home/`, `nixos/`) is shared only between the machines in this repo and
takes its machine facts from the `desktop.*` options in `home/options.nix`.
`SHARED_MODULES.md` has the details and the reasoning.

Another host consumes the shared modules as a flake input:

```nix
inputs.common = {
  url = "github:bornedj/home-nixos";
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.home-manager.follows = "home-manager";
  inputs.sops-nix.follows = "sops-nix";
};
```

and imports `inputs.common.homeModules.default` in its home-manager config.
`nix flake check` evaluates the modules with every feature switched on
(`checks.x86_64-linux.homeModules`), so an option or Lua error shows up here
before a consumer bumps its lock.

## Hosts

`nixosConfigurations.desktop` is my desktop, `nixosConfigurations.framework` is my laptop. To add another
machine:

1. Add `<host name> = mkHost "<host name>";` in `flake.nix`.
2. Create `nixos/hosts/<host name>/` with `default.nix`,
   `configuration.nix`, `hardware-configuration.nix`, `home.nix` and
   `monitors.lua`.
3. In `home.nix` set `desktop.monitors.primary` (for example `eDP-1`),
   `desktop.hyprland.hostConfig`, `desktop.theme.default`, and for a laptop
   `desktop.quickshell.battery.enable` and `desktop.hyprland.laptop.enable`.
4. Opt in to getty autologin or NOPASSWD sudo in `configuration.nix` if
   wanted, and list machine-only unfree packages in `unfreePackages`.
5. Switch once with `sudo nixos-rebuild switch --flake ~/dotfiles#<host name>`.

After the rename from `daniel`, the desktop also needs one explicit
`sudo nixos-rebuild switch --flake ~/dotfiles#desktop`, since the installed
`update` alias still points at `#daniel`.

## Themes

A theme is a pair of wallpapers in `home/programs/theme/themes.nix`. The
primary image drives the matugen palette and is the only image on a
single-monitor host; the optional secondary goes on the second monitor.

- `SUPER + W` opens the theme picker.
- `theme-switch list | current | apply <name> | reapply | colors` is the
  CLI behind it. Matugen runs at switch time, not at build time.
- The choice lives in `~/.local/state/theme/current`. Rebuilds re-apply it,
  and fall back to `desktop.theme.default` when none is saved.
- A new themed program adds an entry to `desktop.theme.templates` whose
  `output` starts with `~/`.

## Lock

`SUPER + SHIFT + Escape` locks with hyprlock. hypridle locks after 10
minutes idle and turns the screens off after 15.

## App launcher

- `SUPER + R` opens the app launcher
- Entries come from hyprland's `DesktopEntries`
- Supports vim commands to navigate app list, with an insert mode for fuzzy
  searching by name
- Applications launch in the focused workspace

## Window Switcher

- `SUPER F` opens the window switcher
- Entries come from hyprland's `TopLevels`
    > Windows with no workspace or address are discarded
- Supports vim commands to navigate window list, with an insert mode for fuzzy
  searching by title and app ID
- The selected window is focused

## TODO
- [x] status bar
    - [x] cpu util
    - [x] gpu util
    - [x] mem util
    - [x] clock
    - [x] workspace selector
    - [x] power icon with drawer
    - [x] network
- [ ] setup screensharing
- [x] setup screenshotting
- [x] matugen setup
    - [x] nvim
    - [x] ghostty
    - [x] hyprland
    - [x] tmux
    - [x] quickshell
    - [x] zen
        > only way to get the hot reload for theme is installing plugins
- [x] application launcher
- [x] window fuzzy finder
- [ ] workspace manager - SUPER tab on windows
- [ ] file explorer
    - using yazi for now, and may not build a gui element
