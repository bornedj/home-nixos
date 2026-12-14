{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  cfg = config.desktop;
  themes = import ./themes.nix;
  json = pkgs.formats.json { };

  themesJson = json.generate "themes.json" (
    lib.mapAttrs (_: theme: {
      inherit (theme) primary sourceColorIndex;
      secondary = theme.secondary or null;
    }) themes
  );

  hostJson = json.generate "host.json" {
    monitors = {
      inherit (cfg.monitors) primary secondary;
    };
    default = cfg.theme.default;
  };

  matugenConfig = (pkgs.formats.toml { }).generate "matugen-config.toml" {
    config.custom_colors = { };
    templates = lib.mapAttrs (_: template: {
      mode = "Dark";
      input_path = template.input;
      output_path = template.output;
    }) cfg.theme.templates;
  };

  # `~/` expanded by the shell at run time, so the script knows every file
  # matugen is about to write without parsing its config.
  outputs = lib.mapAttrsToList (
    _: template: ''"$HOME"/${lib.escapeShellArg (lib.removePrefix "~/" template.output)}''
  ) cfg.theme.templates;

  hyprland = config.wayland.windowManager.hyprland.package;

  themeSwitch = pkgs.writeShellApplication {
    name = "theme-switch";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.procps
      inputs.matugen.packages.${pkgs.stdenv.hostPlatform.system}.default
      hyprland
      config.programs.tmux.package
    ];
    text = ''
      themes=${themesJson}
      host=${hostJson}
      matugen_config=${matugenConfig}
      outputs=(
        ${lib.concatStringsSep "\n    " outputs}
      )
      state_dir="$HOME/.local/state/theme"
      hyprpaper_conf="$HOME/.config/hypr/hyprpaper.conf"
    ''
    + builtins.readFile ./theme-switch.sh;
  };
in
{
  home.packages = [ themeSwitch ];

  home.file.".config/theme/themes.json".source = themesJson;
  home.file.".config/theme/host.json".source = hostJson;
  home.file.".config/matugen/config.toml".source = matugenConfig;

  desktop.theme.templates = {
    ghostty = {
      input = ./templates/ghostty;
      output = "~/.config/ghostty/themes/ghostty";
    };
    nvim = {
      input = ./templates/nvim-colors.lua;
      output = "~/.config/nvim/lua/matugen.lua";
    };
    tmux = {
      input = ./templates/tmux-colors.conf;
      output = "~/.config/tmux/tmux-colors.conf";
    };
    quickshell = {
      input = ./templates/quickshell.json;
      output = "~/.local/state/quickshell/generated/colors.json";
    };
    hyprland = {
      input = ./templates/hyprland.lua;
      output = "~/.config/hypr/modules/colors.lua";
    };
    zen-chrome = {
        input = ./templates/zen-userchrome.css;
        output = "~/.config/zen/generated/userchrome.css";
    };
    zen-content = {
        input = ./templates/zen-usercontent.css;
        output = "~/.config/zen/generated/usercontent.css";
    };
  };

  # After linkGeneration, because on the first switch the outputs are still
  # store symlinks from the previous generation and only linkGeneration
  # removes them; before reloadSystemd so hyprpaper.conf exists when the
  # service restarts. Colors are cosmetic, so a failure warns instead of
  # leaving the rest of the activation undone.
  home.activation.theme = lib.hm.dag.entryBetween [ "reloadSystemd" "onFilesChange" ] [ "linkGeneration" ] ''
    run ${lib.getExe themeSwitch} reapply --no-reload \
      || warnEcho "theme-switch failed; the previous theme files stay in place"
  '';

  programs.zsh.initContent = ''
    _theme_switch() {
      local -a subcommands
      subcommands=(list current 'apply:apply a theme' 'reapply:re-run the saved theme' colors)
      if (( CURRENT == 2 )); then
        _describe command subcommands
      elif [[ $words[2] == apply ]] && (( CURRENT == 3 )); then
        compadd -- ''${(f)"$(theme-switch list)"}
      elif [[ $words[2] == (apply|reapply) ]]; then
        compadd -- --no-reload
      fi
    }
    compdef _theme_switch theme-switch
  '';
}
