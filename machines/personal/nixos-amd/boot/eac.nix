{ config
, lib
, pkgs
, ... }:

# An "eac" boot entry for Easy Anti-Cheat for Linux v2: NixOS on Fedora's signed kernel.
#
# EAC v2 wants Secure Boot with distribution-managed keys, TPM 2.0, an enforcing IOMMU,
# lockdown=integrity and kexec disabled. NixOS has no Microsoft-trusted signing key, so this
# specialisation boots Fedora's chain instead: firmware -> shim (Microsoft UEFI CA 2011) ->
# Fedora's signed grub -> Fedora's signed kernel, with the NixOS initrd and system on top.
# The normal NixOS grub entry is untouched, but it only starts with Secure Boot off.

let
  koji = "https://kojipkgs.fedoraproject.org/packages";

  fedoraVersion = "7.3.7";
  fedoraRelease = "200.fc44";
  modDirVersion = "${fedoraVersion}-${fedoraRelease}.x86_64";

  rpm = name: path: hash: pkgs.fetchurl { url = "${koji}/${path}/${name}"; inherit hash; };

  kernelRpms = [
    (rpm "kernel-core-${modDirVersion}.rpm" "kernel/${fedoraVersion}/${fedoraRelease}/x86_64"
      "sha256-sLrD7XjImYKANzpPft47cjrhyEhj3TjYjje81F+PPNU=")
    (rpm "kernel-modules-core-${modDirVersion}.rpm" "kernel/${fedoraVersion}/${fedoraRelease}/x86_64"
      "sha256-3wCU38u7vodD/uPc+QDDIj8lDFzDtMPfha2uYOVON/M=")
    (rpm "kernel-modules-${modDirVersion}.rpm" "kernel/${fedoraVersion}/${fedoraRelease}/x86_64"
      "sha256-f6GnjB0DEr4G9+WDjH2Y/ufqipaWPGZOfM9FeTJO1TM=")
    # xpad for the xbox controller lives in here
    (rpm "kernel-modules-extra-${modDirVersion}.rpm" "kernel/${fedoraVersion}/${fedoraRelease}/x86_64"
      "sha256-9rc4Cw+ct0VCBaeJxqgqeM6VCHNr6vmMXIFrXgN00lo=")
  ];

  shimRpm = rpm "shim-x64-16.1-10.x86_64.rpm" "shim/16.1/10/x86_64"
    "sha256-UMqK0PCJOptp0leyMsw4/lctfyyBS8muxN9eSSgAzcc=";
  grubRpm = rpm "grub2-efi-x64-2.12-66.fc44.x86_64.rpm" "grub2/2.12/66.fc44/x86_64"
    "sha256-0ThQdEMhWWAjTAjgOOeQkN0jDQt4U6t6V2qiFSz5l2k=";

  unrpm = name: rpms: pkgs.runCommand name { nativeBuildInputs = [ pkgs.libarchive ]; } ''
    mkdir -p $out
    cd $out
    for r in ${lib.concatStringsSep " " rpms}; do
      bsdtar -xf $r
    done
  '';

  # Fedora's files byte for byte: the kernel and every module keep Fedora's signatures.
  # runCommand has no fixup phase, so nothing is stripped or recompressed.
  fedoraTree = unrpm "fedora-kernel-${modDirVersion}" kernelRpms;
  fedoraBoot = unrpm "fedora-shim-grub" [ shimRpm grubRpm ];

  kernelConfigFile = "${fedoraTree}/lib/modules/${modDirVersion}/config";

  # The same shape as nixpkgs' kernel config attrs, read from Fedora's config.
  readConfig = file:
    let
      lines = lib.splitString "\n" (builtins.readFile file);
      kv = l:
        let m = builtins.match "(CONFIG_[A-Za-z0-9_]+)=(.*)" l;
        in lib.optional (m != null) (lib.nameValuePair (builtins.elemAt m 0) (builtins.elemAt m 1));
    in
    lib.listToAttrs (lib.concatMap kv lines);

  kernelConfig =
    let
      cfg = readConfig kernelConfigFile;
      self = {
        isSet = a: cfg ? "CONFIG_${a}";
        getValue = a: cfg."CONFIG_${a}" or null;
        isYes = a: self.getValue a == "y";
        isNo = a: self.getValue a == "n";
        isModule = a: self.getValue a == "m";
        isEnabled = a: self.isYes a || self.isModule a;
        isDisabled = a: !self.isSet a || self.isNo a;
      } // cfg;
    in
    self;

  # NixOS overrides the kernel with its patches and features, which a prebuilt kernel ignores.
  fedoraKernel = lib.makeOverridable
    ({ kernelPatches ? [ ], features ? { }, randstructSeed ? "", ... }:
      (pkgs.runCommand "linux-fedora-${modDirVersion}" {
        nativeBuildInputs = [ pkgs.kmod ];
        passthru = {
          version = fedoraVersion;
          inherit modDirVersion kernelPatches;
          # what Fedora's config has, reported the way nixpkgs kernels do
          features = {
            ia32Emulation = kernelConfig.isYes "IA32_EMULATION";
            efiBootStub = kernelConfig.isYes "EFI_STUB";
          } // features;
          config = kernelConfig;
          configfile = kernelConfigFile;
          isHardened = false;
          buildDTBs = false;
          target = "bzImage";
          inherit randstructSeed;
          structuredExtraConfig = { };
          isZen = false;
          isLibre = false;
          kernelOlder = lib.versionOlder fedoraVersion;
          kernelAtLeast = lib.versionAtLeast fedoraVersion;
          meta.platforms = [ "x86_64-linux" ];
        };
      } ''
        mkdir -p $out/lib/modules
        cp -a ${fedoraTree}/lib/modules/${modDirVersion} $out/lib/modules/
        chmod -R u+w $out/lib/modules
        cp $out/lib/modules/${modDirVersion}/vmlinuz $out/bzImage
        cp ${kernelConfigFile} $out/config
        # Fedora runs depmod at install time, the rpm carries no index
        depmod -b $out ${modDirVersion}
      '')) { };

  # The whole command line of the eac boot. EAC reads it literally, so the normal boot's
  # iommu=pt and its ACS and require-direct overrides are left out rather than overridden,
  # and intel_iommu=on is there because EAC asks for it by name (it does nothing on AMD).
  eacParams = [
    "memtest=17"
    # The bad ram fences of boot.nix, this list replaces the normal one so they have to be here too
    "memmap=2196M!0xab8000000"
    "memmap=32M!0xca8000000"
    "vfio-pci.ids=1002:13c0,1002:1640"
    "usbhid.kbpoll=1"
    "boot.shell_on_fail"
    "rd.systemd.show_status=auto"
    "root=fstab"
    "loglevel=${toString config.boot.consoleLogLevel}"
    "amdgpu.ppfeaturemask=0xfffd7fff"
    "lsm=lockdown,landlock,yama,bpf"
    "lockdown=integrity"
    "iommu.passthrough=0"
    "amd_iommu=on"
    "intel_iommu=on"
    "sysctl.kernel.kexec_load_disabled=1"
  ];
in
{
  specialisation.eac.configuration = {
    system.nixos.tags = [ "eac" ];

    boot.kernelPackages = lib.mkForce (pkgs.linuxPackagesFor fedoraKernel);
    # Neither patches nor out-of-tree modules: lockdown refuses unsigned modules anyway
    boot.kernelPatches = lib.mkForce [ ];
    boot.extraModulePackages = lib.mkForce [ ];
    # openrazer's driver is an out-of-tree module, built against the kernel
    hardware.openrazer.enable = lib.mkForce false;
    boot.kernelModules = lib.mkForce [
      "binfmt_misc" "usbmon" "i2c-dev" "i2c-smbus" "i2c-piix4" "sp5100_tco" "at24" "ee1004" "snd-aloop"
    ];
    # Fedora builds some of these in, which the module closure would otherwise reject
    boot.initrd.allowMissingModules = true;

    boot.kernelParams = lib.mkForce eacParams;

    # The default grub entries stay as they are; this specialisation is booted from Fedora's grub
    boot.loader.grub.extraInstallCommands = lib.mkForce "";
  };

  # Runs when the default system is installed, and reads the eac specialisation of the
  # profile being switched to, so the generated entry always follows the current system.
  boot.loader.grub.extraInstallCommands = ''
    # the install script runs with next to nothing on PATH
    PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.gnugrep pkgs.gnused pkgs.gawk pkgs.util-linux pkgs.efibootmgr ]}:$PATH
    S=/nix/var/nix/profiles/system/specialisation/eac
    if [ -e "$S/kernel" ]; then
      esp=${config.boot.loader.efi.efiSysMountPoint}
      ${pkgs.coreutils}/bin/install -D -m 0644 ${fedoraBoot}/usr/lib/efi/shim/16.1-10/EFI/fedora/shimx64.efi $esp/EFI/fedora/shimx64.efi
      ${pkgs.coreutils}/bin/install -D -m 0644 ${fedoraBoot}/usr/lib/efi/shim/16.1-10/EFI/fedora/mmx64.efi $esp/EFI/fedora/mmx64.efi
      ${pkgs.coreutils}/bin/install -D -m 0644 "${fedoraBoot}/usr/lib/efi/grub2/1:2.12-66.fc44/EFI/fedora/grubx64.efi" $esp/EFI/fedora/grubx64.efi
      ${pkgs.coreutils}/bin/install -D -m 0644 "$(readlink -f $S/kernel)" $esp/eac/vmlinuz
      ${pkgs.coreutils}/bin/install -D -m 0644 "$(readlink -f $S/initrd)" $esp/eac/initrd
      cat > $esp/EFI/fedora/grub.cfg.tmp <<EOF
    set timeout=3
    menuentry "NixOS (EAC, Fedora ${modDirVersion})" {
      search --no-floppy --file --set=root /eac/vmlinuz
      linux /eac/vmlinuz init=$(readlink -f $S/init) $(cat $S/kernel-params)
      initrd /eac/initrd
    }
    EOF
      mv $esp/EFI/fedora/grub.cfg.tmp $esp/EFI/fedora/grub.cfg
      # A firmware entry for shim
      if ! ${pkgs.efibootmgr}/bin/efibootmgr | grep -q "NixOS EAC"; then
        disk=$(${pkgs.util-linux}/bin/findmnt -no SOURCE $esp)
        ${pkgs.efibootmgr}/bin/efibootmgr -q -C -d "/dev/$(${pkgs.util-linux}/bin/lsblk -no PKNAME $disk)" \
          -p "$(cat /sys/class/block/$(basename $disk)/partition)" -L "NixOS EAC" -l '\EFI\fedora\shimx64.efi' || true
      fi
      # the eac entry boots by default: grub-install puts NixOS-boot first on every install, so put it back
      eac=$(${pkgs.efibootmgr}/bin/efibootmgr | sed -n 's/^Boot\([0-9A-F]\{4\}\)\* NixOS EAC.*/\1/p' | head -n 1)
      order=$(${pkgs.efibootmgr}/bin/efibootmgr | sed -n 's/^BootOrder: //p')
      if [ -n "$eac" ]; then
        ${pkgs.efibootmgr}/bin/efibootmgr -q -o "$(echo "$eac,$order" | tr ',' '\n' | awk '!seen[$0]++' | paste -sd,)" || true
      fi
    fi
  '';
}
