{
  pkgs,
  inputs,
  self,
  config,
  lib,
  ...
}:

let 
    programsDir = ./programs;
    entries = builtins.readDir programsDir;
    programs = lib.mapAttrsToList (
        name: type: 
            let
                path = programsDir + "/${name}";
            in
            if type == "regular" && lib.hasSuffix ".nix" name then
                path
            else if type == "directory" && builtins.pathExists (path + "/default.nix") then
                path
            else
                null
    )
    entries;
in
{
  home.username = "daniel";
  home.homeDirectory = "/home/daniel";
  programs.home-manager.enable = true;
  home.stateVersion = "25.11";

  imports = [
    self.homeModules.default
    ./options.nix
    ./sops
    inputs.sops-nix.homeManagerModules.sops
  ] ++
  programs;

  bornedj = {
    flake = {
      dir = "${config.home.homeDirectory}/dotfiles";
    };
    workspace.reposDir = "${config.home.homeDirectory}/github";
    git.enable = true;
    cli.enable = true;
    zsh = {
      enable = true;
      generationRetention = "5d";
      secretsFile = "${config.bornedj.flake.dir}/home/sops/home.yaml";
    };
    agentConfig.enable = true;
    scripts.enable = true;
    tmux = {
      enable = true;
      sessions = [
        {
          name = "configs";
          dir = config.bornedj.flake.dir;
          key = "u";
        }
        {
          name = "github_repos";
          dir = config.bornedj.workspace.reposDir;
          key = "g";
        }
        {
          name = "obsidian";
          dir = "${config.home.homeDirectory}/obsidian";
          key = "o";
        }
      ];
      sessionizerRoots = [ config.bornedj.workspace.reposDir config.home.homeDirectory ];
    };
    nvim = {
      enable = true;
      copilot.enable = true;
      qml.enable = true;
      luaLibraries = [ "${pkgs.hyprland}/share/hypr/stubs" ];
    };
  };

  programs.git.settings.user.email = "borne.danielj@gmail.com";

  home.packages = with pkgs; [
    nodejs_24

    # music
    cider-2
    ardour

    grim
  ];

  programs.discord = {
    enable = true;
  };

}
