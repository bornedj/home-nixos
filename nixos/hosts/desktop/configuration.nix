{ ... }:

{
  imports = [ ./hardware-configuration.nix ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "desktop";

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
  };
  nixpkgs.allowedUnfree = [
    "steam"
    "steam-original"
    "steam-unwrapped"
    "steam-run"
    "steamcmd"
  ];

  # Stateful-data defaults come from the release of the first install; never
  # bump this to follow nixpkgs.
  system.stateVersion = "25.11";
}
