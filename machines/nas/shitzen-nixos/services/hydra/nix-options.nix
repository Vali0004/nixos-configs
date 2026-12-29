{ config
, lib
, pkgs
, ... }:

{
  nix = {
    buildMachines = [
      # TODO: Make this a module
      {
        hostName = config.networking.hostName;
        protocol = null;
        systems = [ "i686-linux" "x86_64-linux" ];
        supportedFeatures = [ "kvm" "nixos-test" "big-parallel" "benchmark" ];
        maxJobs = 4;
      }
    ];
    extraOptions = ''
      allowed-uris = https://github.com https://api.github.com https://codeload.github.com https://raw.githubusercontent.com https://github.com/nixos github:
      experimental-features = nix-command flakes
    '';
    gc = {
      automatic = true;
      dates = "04:00";
      # each night, free enough to leave 100 GiB on the 468 GB root: a day of PureDarwin release images is tens of GB
      options = ''--max-freed "$((100 * 1024**3 - 1024 * $(df -P -k /nix/store | tail -n 1 | ${pkgs.gawk}/bin/awk '{ print $4 }')))"'';
    };
    settings.auto-optimise-store = true;
    # Hydra's default keeps all that a kept or queued build was made from, raw images too. They are in
    # /data/hydra-cache, so the SSD can let go of them
    settings.keep-outputs = lib.mkForce false;
  };

  # Refresh Hydra's build roots before collection. Keep GC away from the
  # midnight jobset evaluation, which can still be creating build roots.
  systemd.services.nix-gc = {
    wants = [ "hydra-update-gc-roots.service" ];
    after = [ "hydra-update-gc-roots.service" ];
  };

  environment.etc."nix/netrc" = {
    user = "hydra";
    source = config.age.secrets.nix-netrc.path;
  };
}