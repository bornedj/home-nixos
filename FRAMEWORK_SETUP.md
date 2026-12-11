# Framework setup and adding themes

The `framework` host is defined in `nixos/hosts/framework/` and registered
in `flake.nix`. What remains is giving the laptop its own sops key, the
first switch, and checking the result on the hardware.

## 1. Give the laptop its own age key

sops can encrypt a file for several age keys, so the laptop gets its own
key rather than a copy of the desktop's. It can then be revoked on its
own.

On the laptop, create the key and note the public key it prints:

```sh
mkdir -p ~/.config/sops/age
nix shell nixpkgs#age -c age-keygen -o ~/.config/sops/age/keys.txt
```

The public key can be printed again later with
`nix shell nixpkgs#age -c age-keygen -y ~/.config/sops/age/keys.txt`.

Add it as a recipient in `home/sops/.sops.yaml`:

```yaml
keys:
  - &daniel age1pr6q5m56rdjsuthlylncsddyqk335fuq5vx850rg6zth5hs7xv0qexkkym
  - &framework age1<laptop public key>
creation_rules:
  - path_regex: .(yaml|json|env|ini)$
    key_groups:
      - age:
        - *daniel
        - *framework
```

On the desktop, which can already decrypt, re-encrypt the file for the new
recipient list. The secrets themselves do not change:

```sh
cd ~/dotfiles/home/sops
sops updatekeys home.yaml
```

Commit `.sops.yaml` and `home.yaml`, push, and pull on the laptop. Until
this is done the laptop cannot decrypt `home.yaml`, and anything that reads
it (the zsh secrets file) fails on the first switch.

## 2. First switch

A fresh install does not have flakes enabled yet; after this switch
`nixos/common.nix` turns them on and the `update` alias builds
`#framework`.

```sh
cd ~/dotfiles
sudo nixos-rebuild switch --flake .#framework \
  --extra-experimental-features 'nix-command flakes'
```

The clone has to live at `~/dotfiles`, the path the `update` alias and the
configs tmux session use. Otherwise set `bornedj.flake.dir` in
`nixos/hosts/framework/home.nix`.

Reboot, log in on tty1, and zsh starts Hyprland.

## 3. Check on the hardware

- The panel resolution and scale look right. `monitors.lua` uses
  `mode = "preferred"` and `scale = "auto"`; set a fixed scale (2 or 1.6)
  if auto picks badly.
- Touchpad: natural scrolling, tap to click, three-finger swipe between
  workspaces.
- Brightness and volume keys.
- The battery widget shows in the bar.
- `SUPER + W` opens the theme picker, `SUPER + SHIFT + Escape` locks.
- `systemctl --user is-active hyprpaper hypridle` reports both active.
- Closing the lid locks the session; `journalctl --user -u hypridle` shows
  why if it does not.

## Adding a theme

A theme is one or two wallpapers. The primary image seeds the colour
palette and is the only image a single-monitor host shows; the optional
secondary goes on the second monitor of the desktop. Themes are shared, so
every theme shows up in the picker on both machines.

1. Copy the image into `home/programs/theme/wallpapers/`, and the second
   image too if the theme is a pair.

2. Pick the source colour. matugen seeds the palette from the Nth most
   dominant colour in the primary image (0 is the most dominant, up to 4).
   Preview each index without writing anything:

   ```sh
   matugen image home/programs/theme/wallpapers/<image> \
     --mode dark --type scheme-tonal-spot \
     --source-color-index 0 --dry-run --show-colors
   ```

3. Add an entry to `home/programs/theme/themes.nix`:

   ```nix
   <name> = {
     primary = ./wallpapers/<image>;
     secondary = ./wallpapers/<second-image>;  # omit for a single image
     sourceColorIndex = 0;
   };
   ```

4. To make it the theme a host starts with, set `desktop.theme.default` in
   that host's `nixos/hosts/<host>/home.nix`. The option only accepts names
   defined in `themes.nix`.

5. `git add` the image and the edits. A flake only sees tracked files, so
   an untracked wallpaper fails the build with "path does not exist".

6. Rebuild with `update`, then pick the theme with `SUPER + W`, or run
   `theme-switch apply <name>`. `theme-switch colors` prints the palette of
   the active theme.

A rebuild keeps whatever theme was last picked. The host default only
applies when nothing has been picked yet, or the picked theme was removed
from `themes.nix`.
