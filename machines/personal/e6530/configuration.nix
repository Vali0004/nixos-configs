{ config
, lib
, pkgs
, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  # E6530: i7-3540M, the HD 4000 drives the panel (keep Optimus on in the BIOS)
  boot = {
    grub = {
      enable = true;
      efi.enable = true;
      # the E6530 firmware only finds EFI/BOOT/BOOTX64.EFI on the internal disk
      efi.removable = true;
      device = "nodev";
    };

    # vfio-pci claims the NVS 5200M, its HDMI audio and the Wi-Fi card for PD test VMs
    extraModprobeConfig = ''
      options vfio-pci ids=10de:0dfc,10de:0bea,8086:422b
      softdep nouveau pre: vfio-pci
      softdep snd_hda_intel pre: vfio-pci
      softdep iwlwifi pre: vfio-pci
    '';
    initrd.kernelModules = [
      "vfio_pci"
      "vfio"
      "vfio_iommu_type1"
    ];
    kernelParams = [
      "intel_iommu=on"
      "iommu=pt"
      "vfio-pci.ids=10de:0dfc,10de:0bea,8086:422b"
    ];
  };

  environment.systemPackages = [
    pkgs.qemu
    (pkgs.writeShellScriptBin "pd-igpu" (builtins.readFile ./pd-igpu.sh))
  ];

  hardware = {
    intel.enable = true;
    intel-gpu.enable = true;
    virtualisation.enable = true;
  };

  networking = {
    hostName = "e6530";
    networkmanager.enable = true;
  };

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMZH6ugtGUEF6OCsgsNTsmxsvOvTMAU7BxZhHe6ZHfxp"
  ];

  services.openssh.enable = true;

  # Fingerprint login on the ControlVault (0a5c:5801, Validity swipe sensor).
  # Templates live on the chip; the driver is a local libfprint patch.
  # Swipe: lightly swipe from the first finger joint toward the fingertip,
  # stop, and lift. Do not apply pressure.
  # pam_fprintd skips remote sessions, so over ssh sudo asks for the password.
  nixpkgs.overlays = [
    (final: prev: {
      libfprint = prev.libfprint.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./libfprint-controlvault.patch ];
      });
    })
  ];

  services.fprintd.enable = true;

  security.pam.services = {
    login.fprintAuth = true;
    sudo.fprintAuth = true;
  };

  # keep the chip out of USB autosuspend
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="0a5c", ATTR{idProduct}=="5801", ATTR{power/control}="on"
  '';

  zfs.enable = false;

  zramSwap.enable = true;

  system.stateVersion = "26.11";
}
