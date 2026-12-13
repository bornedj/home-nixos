{ pkgs, ... }:

{
    home.packages = with pkgs; [
        ascii-image-converter
        ansilove
        durdraw
        (callPackage ../../pkgs/gifterm.nix {})
    ];
}
