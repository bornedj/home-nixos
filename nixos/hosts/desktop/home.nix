{ ... }:

{
  imports = [ ../../../home/programs/steam ];

  bornedj.flake.host = "desktop";

  desktop = {
    monitors = {
      # sceptre, 144Hz, holds the terminal
      primary = "DP-4";
      # benq, rotated
      secondary = "DP-5";
    };
    hyprland.hostConfig = ./monitors.lua;
    theme.default = "ocean";
    quickshell.gpu = "nvidia";
  };
}
