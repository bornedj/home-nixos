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
    theme.default = "eclipse";
    quickshell.battery.enable = true;
  };
}
