{
  config,
  pkgs,
  lib,
  zen-browser,
  matugen,
  quickshell,
  ...
}:

{
  options.nixpkgs.allowedUnfree = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = ''
      Unfree package names. A list option so each module can allow the
      packages it brings in, instead of one central list.
    '';
  };

  config = {
    nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) config.nixpkgs.allowedUnfree;
    nixpkgs.allowedUnfree = [
      "discord"
      "discord-unwrapped"
      "cider-2"
      "widevine-cdm"
      "copilot.vim"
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

    services.printing.enable = true;

    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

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
    ];

    services.getty.autologinUser = "daniel";
    programs.hyprland.enable = true;
    # hyprlock authenticates through PAM and cannot unlock without a service
    security.pam.services.hyprlock = { };

    fonts.packages = with pkgs; [ maple-mono.NF-unhinted ];
  };
}
