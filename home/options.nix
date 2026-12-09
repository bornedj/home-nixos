# Host facts the shared desktop layer under home/ reads. Each machine sets
# these in nixos/hosts/<name>/home.nix.
#
# These are declared here, not in modules/home/, on purpose: modules/home/ is
# the cross-repo export (`homeModules`) and its options must make sense on any
# machine that imports it. A Hyprland desktop with named monitors only exists
# in this repo, so these options stay in-repo and are not exported.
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
    };

    theme.default = mkOption {
      type = types.str;
      description = "Theme applied when no theme has been picked yet.";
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
