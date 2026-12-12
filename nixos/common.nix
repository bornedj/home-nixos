{
  config,
  pkgs,
  lib,
  zen-browser,
  matugen,
  quickshell,
  ...
}:

let
    # audio interface setup
    focusrite = {
        packages = with pkgs; [
            scarlett2
            alsa-scarlett-gui
        ];
        vars = {
            SCARLETT2_FIRMWARE_DIR = "${pkgs.scarlett2}/share/firmware";
        };
    };
in
{
  # Top-level rather than under nixpkgs.* so it cannot clash with a future
  # upstream option. A list so each module allows the packages it brings in.
  options.unfreePackages = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Names of unfree packages allowed by allowUnfreePredicate.";
  };

  config = {
    nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) config.unfreePackages;
    programs.steam = {
        enable = true;
        remotePlay.openFirewall = true;
        dedicatedServer.openFirewall = true;
        localNetworkGameTransfers.openFirewall = true;
    };

    unfreePackages = [
      "discord"
      "discord-unwrapped"
      "cider-2"
      "widevine-cdm"
      "copilot.vim"
      "steam"
      "steam-original"
      "steam-unwrapped"
      "steam-run"
      "steamcmd"
    ];

    networking.networkmanager.enable = true;

    time.timeZone = "America/New_York";

    i18n.defaultLocale = "en_US.UTF-8";
    i18n.extraLocaleSettings = {
      LC_ADDRESS = "en_US.UTF-8";
      LC_IDENTIFICATION = "en_US.UTF-8";
      LC_MEASUREMENT = "en_US.UTF-8";
      LC_MONETARY = "en_US.UTF-8";
      LC_NAME = "en_US.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
      LC_PAPER = "en_US.UTF-8";
      LC_TELEPHONE = "en_US.UTF-8";
      LC_TIME = "en_US.UTF-8";
    };

    services.displayManager.ly = {
      enable = true;
      settings = {
          animation = "doom";

          bigclock = true;
          hide_borders = true;
      };
    };
    services.printing.enable = true;

    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    security.sudo.extraRules = [
        {
          users = [ "daniel" ];
          commands = [
            {
              command = "ALL";
              options = [ "NOPASSWD" ];
            }
          ];
        }
    ];

    users.users.daniel = {
      isNormalUser = true;
      description = "Daniel borne";
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
      shell = pkgs.zsh;
    };
    programs.zsh.enable = true;
    environment.shells = [ pkgs.zsh ];

    nix.settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [
        "root"
        "daniel"
      ];
      auto-optimise-store = true;
    };
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 1w";
    };

    environment.variables = {} // focusrite.vars;

    environment.systemPackages = with pkgs; [
      vim
      git
      zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
      ghostty
      kitty # fallback terminal in case the hyprland binds are broken
      hyprpaper
      matugen.packages.${pkgs.stdenv.hostPlatform.system}.default
      quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default
      fd
      pavucontrol
      ly
    ] ++ focusrite.packages;

    programs.hyprland.enable = true;
    # hyprlock authenticates through PAM and cannot unlock without a service
    security.pam.services.hyprlock = { };

    fonts.packages = with pkgs; [ maple-mono.NF-unhinted material-symbols ];
  };
}
