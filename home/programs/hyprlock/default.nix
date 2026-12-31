{ config, lib, pkgs, ... }:

let
  hyprctl = lib.getExe' config.wayland.windowManager.hyprland.package "hyprctl";
  colorsOutput = "~/.config/hypr/hyprlock-colors.conf";
  colorsFile = "${config.home.homeDirectory}/${lib.removePrefix "~/" colorsOutput}";
  loginctl = "${pkgs.systemd}/bin/loginctl";
  lockCmd = "${lib.getExe' pkgs.procps "pidof"} hyprlock || ${lib.getExe config.programs.hyprlock.package}";
  dpms = action: "${hyprctl} dispatch 'hl.dsp.dpms({ action = \"${action}\" })'";
  font = "Maple Mono NF";
in
{
  # hyprlock reads its palette from a matugen output, which only exists once
  # theme-switch has run. The defaults below are declared before the source
  # line so the lock screen still renders when that file is missing or stale.
  desktop.theme.templates.hyprlock = {
    input = ./templates/hyprlock-colors.conf;
    output = colorsOutput;
  };

  programs.hyprlock = {
    enable = true;
    settings = {
      "$lock_wallpaper" = "screenshot";
      "$lock_surface" = "rgba(1e1e2ecc)";
      "$lock_text" = "rgb(cdd6f4)";
      "$lock_text_muted" = "rgb(a6adc8)";
      "$lock_accent" = "rgb(89b4fa)";
      "$lock_check" = "rgb(a6e3a1)";
      "$lock_error" = "rgb(f38ba8)";

      source = colorsFile;

      general = {
        hide_cursor = true;
        ignore_empty_input = true;
      };

      animations = {
        enabled = true;
      };

      bezier = [ "easeOutQuint, 0.22, 1, 0.36, 1" ];
      animation = [
        "fadeIn, 1, 3, easeOutQuint"
        "fadeOut, 1, 3, easeOutQuint"
      ];

      background = [
        {
          path = "$lock_wallpaper";
          blur_passes = 3;
          blur_size = 8;
          brightness = 0.6;
        }
      ];

      label = [
        {
          text = "$TIME";
          color = "$lock_text";
          font_size = 96;
          font_family = font;
          position = "0, 160";
          halign = "center";
          valign = "center";
        }
        {
          text = "$USER";
          color = "$lock_text_muted";
          font_size = 18;
          font_family = font;
          position = "0, 70";
          halign = "center";
          valign = "center";
        }
      ];

      input-field = [
        {
          size = "320, 56";
          position = "0, -40";
          halign = "center";
          valign = "center";
          rounding = 12;
          outline_thickness = 3;
          dots_size = 0.25;
          dots_spacing = 0.3;
          dots_center = true;
          fade_on_empty = false;
          hide_input = false;
          font_family = font;
          font_color = "$lock_text";
          inner_color = "$lock_surface";
          outer_color = "$lock_accent";
          check_color = "$lock_check";
          fail_color = "$lock_error";
          placeholder_text = "<i>Password</i>";
          fail_text = "$FAIL ($ATTEMPTS)";
        }
      ];
    };
  };

  services.hypridle = {
    enable = true;
    systemdTarget = "hyprland-session.target";
    settings = {
      general = {
        lock_cmd = lockCmd;
        before_sleep_cmd = "${loginctl} lock-session";
        after_sleep_cmd = dpms "on";
      };

      listener = [
        {
          timeout = config.desktop.hypridle.timeout;
          on-timeout = "${loginctl} lock-session";
        }
        {
          timeout = 900;
          on-timeout = dpms "off";
          on-resume = dpms "on";
        }
      ];
    };
  };
}
