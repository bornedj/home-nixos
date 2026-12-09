{ config, lib, pkgs, ... }:

let
  cfg = config.desktop;
  hostVars = lib.generators.toLua { } {
    inherit (cfg.monitors) primary secondary;
    cursor_monitor = cfg.hyprland.cursorMonitor;
    laptop = cfg.hyprland.laptop.enable;
  };
  systemd = config.wayland.windowManager.hyprland.systemd;
  # Hyprland loads hyprland.lua, so the exec-once line home-manager writes to
  # hyprland.conf never runs. Without it hyprland-session.target stays
  # inactive and services bound to it (hyprpaper) never start.
  sessionStart = lib.concatStringsSep " && " (
    [
      "${pkgs.dbus}/bin/dbus-update-activation-environment --systemd ${lib.concatStringsSep " " systemd.variables}"
    ]
    ++ systemd.extraCommands
  );
  sessionLua = ''
    hl.on("hyprland.start", function ()
        hl.exec_cmd(${lib.generators.toLua { } sessionStart})
    end)
    hl.on("hyprland.shutdown", function ()
        hl.exec_cmd("systemctl --user stop hyprland-session.target")
    end)
  '';
in
{
  wayland.windowManager.hyprland = {
      enable = true;
      systemd.enable = true;
      # home-manager switched the default to "lua" and warns while
      # stateVersion is below 26.05. The lua config here is written by
      # home.file below, so the generated file stays hyprland.conf.
      configType = "hyprlang";
  };

  services.hyprpaper.enable = true;

  home.file.".config/hypr/hyprland.lua" = {
      source = ./hyprland.lua;
      force = true;
  };
  home.file.".config/hypr/modules" = {
      source = ./modules;
      recursive = true;
      force = true;
  };
  home.file.".config/hypr/modules/host.lua" = {
      source = cfg.hyprland.hostConfig;
      force = true;
  };
  home.file.".config/hypr/modules/host-vars.lua" = {
      text = "return ${hostVars}\n";
      force = true;
  };

  home.file.".config/hypr/modules/session.lua" = {
      text = sessionLua;
      force = true;
  };

  home.file.".config/hypr/hyprpaper.conf".source = ./wallpapers/hyprpaper.conf;
  home.file."Pictures/wallpapers/zoro-luffy-ocean.jpg".source = ./wallpapers/zoro-luffy-ocean.jpg;
  home.file."Pictures/wallpapers/vagabond-water.jpg".source = ./wallpapers/vagabond-water.jpg;
}
