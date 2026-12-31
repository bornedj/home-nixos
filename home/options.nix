# Host facts the shared desktop layer under home/ reads. Each machine sets
# these in nixos/hosts/<name>/home.nix.
{ config, lib, ... }:

let
  inherit (lib) mkOption mkEnableOption types;
in
{
  options.desktop = {
    monitors = {
      primary = mkOption {
        type = types.str;
        description = "Output name of the main monitor, e.g. DP-4 or eDP-1.";
      };
      secondary = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Output name of the second monitor, if the host has one.";
      };
    };

    hyprland = {
      hostConfig = mkOption {
        type = types.path;
        description = ''
          Lua file with the host's monitors, workspace rules and window
          placement. Deployed as ~/.config/hypr/modules/host.lua and reads
          its monitor names from modules/host-vars.lua.
        '';
      };
      cursorMonitor = mkOption {
        type = types.str;
        default = config.desktop.monitors.primary;
        defaultText = lib.literalExpression "config.desktop.monitors.primary";
        description = "Monitor the cursor starts on.";
      };
      laptop.enable = mkEnableOption "touchpad, workspace swipe and brightness keys";
      sensitivity = mkOption {
        type = types.float;
        default = 0.0;
        description = "Cursor sensitivity, defaults to hyprland default of 0.0";
      };
    };

    hypridle = {
        timeout = mkOption {
            type = types.number;
            default = 600;
            description = "Time before hypridle locks screen.";
        };
    };

    theme = {
      default = mkOption {
        type = types.enum (builtins.attrNames (import ./programs/theme/themes.nix));
        description = "Theme applied when no theme has been picked yet.";
      };

      zenProfile = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = ".zen/xxxxxxxx.Default Profile";
        description = "Home-relative path to the Zen browser profile.";
      };

      templates = mkOption {
        type = types.attrsOf (
          types.submodule {
            options = {
              input = mkOption {
                type = types.path;
                description = "Matugen template.";
              };
              output = mkOption {
                type = types.strMatching "~/.+";
                example = "~/.config/ghostty/themes/ghostty";
                description = ''
                  Final location of the rendered template, `~` for the home
                  directory. theme-switch has matugen write here directly.
                '';
              };
            };
          }
        );
        default = { };
        description = "Files rendered with the active theme's colors.";
      };
    };

    quickshell = {
      gpu = mkOption {
        type = types.nullOr (types.enum [ "nvidia" ]);
        default = null;
        description = "GPU vendor to show a usage widget for in the bar.";
      };
      battery.enable = mkEnableOption "the battery widget in the bar";
    };
  };
}
