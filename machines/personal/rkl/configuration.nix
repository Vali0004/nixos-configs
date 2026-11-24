{ config
, lib
, pkgs
, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  # i7-11700K, UHD 750, 8 GB, on the Fujitsu SATA disk
  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  hardware = {
    intel.enable = true;
    intel-gpu.enable = true;
    virtualisation.enable = true;
  };

  networking = {
    hostName = "rkl";
    networkmanager.enable = true;
  };

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMZH6ugtGUEF6OCsgsNTsmxsvOvTMAU7BxZhHe6ZHfxp"
  ];

  services.openssh.enable = true;

  zfs.enable = false;

  # 8 GB of RAM
  zramSwap.enable = true;

  system.stateVersion = "26.11";
}
