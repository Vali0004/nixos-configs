{ config, lib, pkgs, modulesPath, ... }:

# Building:
# nix-build '<nixpkgs/nixos/release.nix>' --arg configuration ./vali.nix -A iso_minimal.x86_64-linux
# OR
# nix build .#packages.x86_64-linux.deployIso
{
  imports = [
    "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix"
    boot/boot.nix
    ../modules/networking/hosts.nix
    ../modules/nix/settings.nix
    ../modules/environment/shell-aliases.nix
    ./pkgs.nix
  ];

  networking = {
    hostName = "nixos-installer";
    hostId = "2632ac4c";
    networkmanager.enable = lib.mkForce false;
    useDHCP = true;
    usePredictableInterfaceNames = false;
  };

  users.users = let
    my_keys = import ../ssh_keys_personal.nix;
    common_keys = import ../ssh_keys.nix;
  in {
    root.openssh.authorizedKeys.keys = my_keys ++ common_keys;
    vali = {
      extraGroups = [
        "wheel"
      ];
      isNormalUser = true;
      initialPassword = "hunter2";
      openssh.authorizedKeys.keys = my_keys ++ common_keys;
    };
  };

  system.stateVersion = lib.mkForce "25.11";
}
