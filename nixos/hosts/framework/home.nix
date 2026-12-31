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
    hypridle.timeout = 600;
    theme.default = "eclipse";
    theme.zenProfile = "/home/daniel/.config/zen/67htnk47.Default Profile";
    quickshell.battery.enable = true;
  };
}
