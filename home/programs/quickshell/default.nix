{ config, lib, pkgs, ... }:

let
    cfg = config.desktop.quickshell;

    # The QML is static, so per-host widget gating is baked into a singleton
    # that the bar reads.
    hostConfig = pkgs.writeText "HostConfig.qml" ''
        pragma Singleton

        import Quickshell

        Singleton {
            readonly property bool gpu: ${lib.boolToString (cfg.gpu == "nvidia")}
            readonly property bool battery: ${lib.boolToString cfg.battery.enable}
        }
    '';
in
{
    programs.quickshell = {
        enable = true;
        configs = {
            "shell.qml" = ./shell.qml;
            "Colors.qml" = ./Colors.qml;
            "HostConfig.qml" = hostConfig;
        };
    };

    home.file.".config/quickshell/services" = {
        source = ./services;
        recursive = true;
    };

    home.file.".config/quickshell/components" = {
        source = ./components;
        recursive = true;
    };

    home.file.".config/quickshell/containers" = {
        source = ./containers;
        recursive = true;
    };

    home.file.".config/quickshell/assets" = {
        source = ./assets;
        recursive = true;
    };

    # this is the build location, so running qs
    # generates the needed lsp information
    # then it needs to be symlinked to in the repo
    home.file.".config/quickshell/.qmlls.ini" = {
        text = "";
        force = true;
    };
}
