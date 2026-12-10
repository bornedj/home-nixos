{ pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Panther Lake support (graphics, NPU, power management) only lands in
  # recent kernels.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Mesa has no VA-API driver for Intel's current GPUs; without iHD, video in
  # the browser decodes on the CPU and drains the battery.
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];

  networking.hostName = "framework";

  # The quickshell battery widget reads UPower.
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.fwupd.enable = true;
  hardware.bluetooth.enable = true;

  # The brightness keys in the hyprland laptop module call brightnessctl.
  environment.systemPackages = [ pkgs.brightnessctl ];

  # Stateful-data defaults come from the release of the first install; never
  # bump this to follow nixpkgs.
  system.stateVersion = "26.11";
}
