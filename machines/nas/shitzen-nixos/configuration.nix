{ config
, lib
, pkgs
, modulesPath
, ... }:

{
  imports = [
    "${modulesPath}/installer/scan/not-detected.nix"

    boot/boot.nix

    modules/agenix.nix
    #modules/nvidia.nix
    modules/wireguard.nix
    modules/wireguard-internal.nix

    services/chat/matrix.nix

    services/hydra/hydra.nix
    services/hydra/nix-options.nix

    services/filehosting/media/jellyfin.nix
    services/filehosting/media/kavita.nix

    services/filehosting/gitea-runner.nix
    services/filehosting/gitea.nix
    #services/filehosting/nextcloud.nix
    services/filehosting/nfs.nix
    services/filehosting/samba.nix
    services/filehosting/zipline.nix
    services/filehosting/pd-releases.nix
    services/filehosting/pd-docs-staging.nix

    services/mail/server.nix
    services/mail/sogo.nix

    services/minecraft/default.nix
    services/minecraft/mapper.nix

    services/monitoring/prometheus.nix
    services/monitoring/grafana.nix

    services/server/anubis.nix
    services/server/memcached.nix
    services/server/nginx.nix
    services/server/oauth2.nix
    services/server/syncplay.nix

    services/sql/mysql.nix
    services/sql/postgresql.nix

    services/torrenting/arr/flaresolverr.nix
    services/torrenting/arr/lidarr.nix
    services/torrenting/arr/prowlarr.nix
    services/torrenting/arr/radarr.nix
    services/torrenting/arr/readarr.nix
    services/torrenting/arr/sonarr.nix

    services/torrenting/flood.nix
    services/torrenting/rtorrent-exporter.nix
    services/torrenting/rtorrent.nix

    services/virtualisation/dockge.nix

    services/cors-anywhere.nix
    services/llama-cpp.nix
    services/pterodactyl.nix
    services/searxng.nix
    #services/stable-diffusion-cpp.nix
    services/toxvpn.nix
    services/ttyd.nix
    services/vaultwarden.nix
  ];

  acme.enable = true;

  systemd.services = {
    dovecot = lib.mkNamespace {};
    matrix-synapse = lib.mkNamespace {};
    minecraft-server-prod = lib.mkIf config.minecraft.prod (lib.mkNamespace {});
    nginx = lib.mkNamespace {};
    oauth2-proxy = lib.mkNamespace {};
    postfix = lib.mkNamespace {};
    postfix-setup = lib.mkNamespace {};
    rspamd = lib.mkNamespace {};
    rtorrent = lib.mkNamespace {};
  };

  environment.systemPackages = with pkgs; [
    # Verus Miner
    srbminer-multi
    # Better TOP
    btop
    # DNS info
    dig
    # DMI standard decode
    dmidecode
    # EFI Boot Manager
    efibootmgr
    # Ethernet Tool
    ethtool
    # Quick fetch hardware - Modern Neofetch
    fastfetch
    # GNU Debugger
    gdb
    # Go (back) In Time - Version tracking
    git
    # Hardrive Paramaters
    hdparm
    # Internet Utilites
    inetutils
    # Internet Performance Test
    iperf
    # Java Development Kit
    jdk
    # Powershell - Kill all processes
    killall
    #stable-diffusion-cpp-vulkan
    # List Hardware
    lshw
    # List Processes Of
    lsof
    # List SCSI
    lsscsi
    # Universal Serial Bus Utilites
    usbutils
    magic-wormhole
    # Media Information
    mediainfo
    # Memory Tester
    memtester
    # Mini Certificate Authority
    minica
    mkp224o
    # NCurses Disk Utility
    ncdu
    # Network Tools
    net-tools
    # Network Discovery IPv6
    ndisc6
    # Network MAP
    nmap
    openssl
    # PCI Utilities
    pciutils
    powerjoular
    powertop
    redis
    # Better grep
    ripgrep
    screen
    sg3_utils
    sqlite-interactive
    # S.M.A.R.T monitor tools
    smartmontools
    # Terminal mux
    tmux
    # Internet Route Tracer
    traceroute
    # Terminal Wireshark
    tshark
    # Unarchive ZIP files
    unzip
    # Web Get
    wget
    # ZIP Archive Tool
    zip
    mesa
    # Vulkan
    vulkan-tools
  ];

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/9ffafbc0-8e3a-4f71-80e8-c9f225398340";
      fsType = "ext4";
      options = [ "data=journal" ];
    };
    "/boot" = {
      device = "/dev/disk/by-uuid/9E79-76DF";
      fsType = "vfat";
      options = [ "fmask=0022" "dmask=0022" ];
    };
    "/data" = {
      device = "zpool/data";
      fsType = "zfs";
      options = [ "zfsutil" "nofail" ];
    };
  };

  hardware = {
    amd.enable = true;
    amdgpu = {
      enable = false;
      allowOverclocking = true;
      rocmSupport = true;
    };
    intel-gpu = {
      enable = false;
      computeSupport = true;
      mediaSupport = true;
    };
  };

  networking = {
    firewall = {
      # SMTP is open
      # SMTPS is open
      # SMTP (with STARTTLS) is open
      # IMAPS is open
      # SPOP3 is open
      # SSH is open
      # rtorrent is open
      allowedTCPPorts = [
        80 # HTTP
        443 # HTTPS
        5000 # OnTheSpot
        5201 # iperf
        8080 # llama.cpp
        8090 # stable-diffusion.cpp
      ];
      allowedUDPPorts = [
        5201 # iperf
      ];
    };
    hostId = "0626c0ac";
    hostName = "shitzen-nixos";
    interfaces = {
      enp3s0.useDHCP = true;
    };
    useDHCP = false;
  };

  nix.settings.keep-derivations = true;

  services.kresd.enable = lib.mkForce false;
  services.kresd.instances = 0;

  swapDevices = [{
    device = "/var/lib/swap";
    size = 16384;
  }];

  users.users = {
    vali.extraGroups = [ "video" "render" ];
    root.openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGWxSLK5fZYYfrGT/B0trFhaToJYtoUp+GsAy9a/e2Mo"
    ];
  };

  zfs.autoSnapshot.enable = true;
}