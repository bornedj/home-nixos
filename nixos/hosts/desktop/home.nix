{ ... }:

{
  imports = [ ../../../home/programs/steam ];

  bornedj.flake.host = "desktop";

  desktop = {
    monitors = {
      primary = "DP-4";
      secondary = "DP-5";
    };
    hyprland.hostConfig = ./monitors.lua;
    hypridle.timeout = 15 * 60;
    theme.default = "water";
    quickshell.gpu = "nvidia";
  };
}
