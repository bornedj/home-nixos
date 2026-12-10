{ ... }:
{
  programs.ghostty = {
      enable = true;
      enableZshIntegration = true;
      installVimSyntax = true;
      settings = {
          theme = "ghostty";
          cursor-style = "block";
          shell-integration-features = "no-cursor";
      };
  };
}
