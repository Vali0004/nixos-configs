{ lib, ... }:

# A "pd-gpu" boot entry for PureDarwin GPU tests: vfio-pci claims the Radeon 610M (1002:1506) and its
# HDMI audio (1002:1640) at boot, before amdgpu or snd_hda_intel can. Handing the iGPU over at runtime
# hangs it (RDNA 2 can not be reset once amdgpu has run), so it has to be bound from the start. NixOS
# runs headless in this entry, reach it over ssh. The normal entry is untouched.
{
  specialisation.pd-gpu.configuration = {
    system.nixos.tags = [ "pd-gpu" ];
    boot.kernelParams = [ "vfio-pci.ids=1002:1506,1002:1640" ];
    boot.initrd.kernelModules = [ "vfio_pci" "vfio" "vfio_iommu_type1" ];
    boot.extraModprobeConfig = ''
      softdep amdgpu pre: vfio-pci
      softdep snd_hda_intel pre: vfio-pci
    '';
    services.displayManager.sddm.enable = lib.mkForce false;
  };
}
