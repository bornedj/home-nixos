{
  pkgs,
}:

pkgs.vimUtils.buildVimPlugin {
  name = "vim-dadbod-ui";
  src = pkgs.fetchFromGitHub {
    owner = "bornedj";
    repo = "vim-dadbod-ui";
    rev = "fix/oracle-table-name-truncation-237";
    hash = "sha256-zJVcnaqBmLMDZKoV2Dx4SAM4+NSgR+l+oXbOnh4HH+Y=";
  };
}
