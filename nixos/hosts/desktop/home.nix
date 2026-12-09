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
    theme.default = "ocean";
    quickshell.gpu = "nvidia";
  };
}
