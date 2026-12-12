{ ... }:

{
  imports = [ ../../../home/programs/steam ];

  bornedj.flake.host = "framework";

  desktop = {
    monitors = {
      primary = "eDP-1";
    };
    hyprland.hostConfig = ./monitors.lua;
    hyprland.laptop.enable = true;
    hyprland.sensitivity = 0.4;
    theme.default = "eclipse";
    quickshell.battery.enable = true;
  };
}
