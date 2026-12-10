{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./nvidia.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "desktop";

  services.getty.autologinUser = "daniel";

  # Stateful-data defaults come from the release of the first install; never
  # bump this to follow nixpkgs.
  system.stateVersion = "25.11";
}
