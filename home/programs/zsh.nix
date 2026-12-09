{ pkgs, ... }:

{
  programs.zsh = {
    oh-my-zsh.theme = "fwalch";

    loginExtra = ''
      if [ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" = 1 ]; then
          start-hyprland
      fi
      tmux source ~/.config/tmux/tmux.conf
    '';

    sessionVariables.QMLLS_BUILD_DIRS = "${pkgs.quickshell}/bin";
  };
}
