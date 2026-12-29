{ config
, lib
, pkgs
, ... }:

{
  services.nginx.virtualHosts."hydra.lab004.dev" = {
    enableACME = true;
    forceSSL = true;

    # Ask robots not to scrape hydra, it has various expensive endpoints
    locations."=/robots.txt".alias = pkgs.writeText "hydra.lab004.dev-robots.txt" ''
      User-agent: *
      Disallow: /
      Allow: /$
    '';

    locations."/" = lib.mkProxy {
      ip = "$upstream";
      hasPort = false;
      config = ''
        limit_req zone=hydra-server burst=5;
      '';
    };

    # past Anubis: the binary cache, build downloads, and a job's latest download, which redirects to one, so
    # the site's download links work from curl and wget
    locations."~ ^(/nix-cache-info$|/build/\\d+/download/|/job/[^/]+/[^/]+/[^/]+/latest/download/|/.*\\.narinfo$|/nar/.*)" = lib.mkProxy {
      ip = "hydra-server";
      hasPort = false;
    };

    # pd-update's index: the files of the last good channel build. It goes to a download link, which is past Anubis
    locations."~ ^/channels/unstable/([A-Za-z0-9._-]+)$".return =
      "302 /job/puredarwin/ci-hydra/channel.unstable/latest/download/$1";

    locations."/static/" = {
      alias = "${config.services.hydra.package}/libexec/hydra/root/static/";
    };
  };

  services.nginx.virtualHosts."hydra.kursu.dev" = {
    enableACME = true;
    forceSSL = true;

    # Ask robots not to scrape hydra, it has various expensive endpoints
    locations."=/robots.txt".alias = pkgs.writeText "hydra.kursu.dev-robots.txt" ''
      User-agent: *
      Disallow: /
      Allow: /$
    '';

    locations."/" = lib.mkProxy {
      ip = "$upstream";
      hasPort = false;
      config = ''
        limit_req zone=hydra-server burst=5;
      '';
    };

    locations."~ ^(/nix-cache-info$|/build/\\d+/download/|/.*\\.narinfo$|/nar/.*)" = lib.mkProxy {
      ip = "hydra-server";
      hasPort = false;
    };

    locations."/static/" = {
      alias = "${config.services.hydra.package}/libexec/hydra/root/static/";
    };
  };

  services.nginx.virtualHosts."hydra.fuckk.lol" = {
    enableACME = true;
    forceSSL = true;

    # Ask robots not to scrape hydra, it has various expensive endpoints
    locations."=/robots.txt".alias = pkgs.writeText "hydra.fuckk.lol-robots.txt" ''
      User-agent: *
      Disallow: /
      Allow: /$
    '';

    locations."/" = lib.mkProxy {
      ip = "$upstream";
      hasPort = false;
      config = ''
        limit_req zone=hydra-server burst=5;
      '';
    };

    locations."~ ^(/nix-cache-info$|/build/\\d+/download/|/.*\\.narinfo$|/nar/.*)" = lib.mkProxy {
      ip = "hydra-server";
      hasPort = false;
    };

    locations."/static/" = {
      alias = "${config.services.hydra.package}/libexec/hydra/root/static/";
    };
  };

  systemd.services.hydra-init.preStart = lib.mkAfter ''
    originalConf=$(readlink -f /var/lib/hydra/hydra.conf)

    cp "$originalConf" /var/lib/hydra/hydra.conf.tmp

    token=$(tr -d '\n' < ${config.age.secrets.hydra-github-token.path})
    sed -i "s/TOKEN1/$token/g" /var/lib/hydra/hydra.conf.tmp
  '';

  services.hydra = {
    enable = true;
    # TODO: Make this a proper module
    extraConfig = ''
      binary_cache_secret_key_file = /var/hydra-lab004-cache-priv-key.pem
      store-uri = file:///nix/store?secret-key=/var/hydra-lab004-cache-priv-key.pem
      max_output_size = ${toString (1024*1024*1024*3)} # 3gig
      max_concurrent_evals = 1
      evaluator_initial_heap_size = ${toString (1024*1024*1024)} # 1gig
      # the evaluator budget is workers times this, in MiB: release-gate and sources-tarball outgrew the 4096 default
      evaluator_workers = 1
      evaluator_max_memory_size = 12288
      <github_authorization>
        Vali0004 = TOKEN1
        xenon-emu = TOKEN1
      </github_authorization>
      <githubstatus>
        jobs = xenon-emu:xenon.*
        inputs = xenon
        excludeBuildFromContext = 1
      </githubstatus>
    '';
    hydraURL = "https://hydra.lab004.dev";
    listenHost = "0.0.0.0";
    maxServers = 10;
    maxSpareServers = 2;
    minSpareServers = 1;
    minimumDiskFree = 2;
    minimumDiskFreeEvaluator = 1;
    notificationSender = "diorcheats.vali@gmail.com";
    port = 3001;
    useSubstitutes = true;
  };

  users.users.hydra-www.extraGroups = [ "hydra" ];

  # The queue runner no longer reads build machine files: builders run hydra-builder and connect to it over gRPC,
  # presenting a token from tokenPaths. It listens on the LAN for the desktop (nixos-amd), and this machine runs
  # its own agent too.
  services.hydra.queueRunner = {
    grpc.address = "0.0.0.0";
    settings.tokenPaths = [ "/var/lib/hydra/builder-token" ];
    # PureDarwin's kernel and libSystem builds log far more than the 64 MiB default
    settings.maxLogSize = 1024 * 1024 * 1024;
    # "Static" ignores the builders' maxJobs, so PureDarwin's CI ran 7 builds at once and hung the box.
    # this honours maxJobs and still backs off under cpu/memory pressure
    settings.machineFreeFn = "DynamicWithMaxJobLimit";
    # build outputs go to a signed binary cache on the ZFS pool instead of filling the root SSD's /nix/store
    settings.remoteStoreAddr = [ "file:///data/hydra-cache?compression=zstd&secret-key=/var/hydra-lab004-cache-priv-key.pem" ];
  };
  # zpool/data/hydra-cache (zstd, atime off), created by hand as the other datasets are
  fileSystems."/data/hydra-cache" = {
    device = "zpool/data/hydra-cache";
    fsType = "zfs";
  };
  systemd.tmpfiles.rules = [ "d /data/hydra-cache 0775 hydra-queue-runner hydra -" ];
  systemd.services.hydra-queue-runner = {
    requires = [ "data-hydra\\x2dcache.mount" ];
    after = [ "data-hydra\\x2dcache.mount" ];
    serviceConfig.ReadWritePaths = [ "/data/hydra-cache" ];
    # it copies finished outputs into the cache by running nix copy, which has to be on its PATH
    path = [ config.nix.package ];
  };
  networking.firewall.interfaces.enp3s0.allowedTCPPorts = [ 50051 ];

  imports = [ ../../../../../modules/services/hydra-builder-patched.nix ];

  services.hydra-builder = {
    enable = true;
    queueRunnerAddr = "http://127.0.0.1:50051";
    authorizationFile = "/var/lib/hydra/builder-token";
    settings = {
      speedFactor = 1;
      # 16 threads and 46 GiB: 3 jobs at 5 cores each leaves room for everything else on the box
      maxJobs = 3;
      buildCores = 5;
      # stop taking jobs well before the machine starts thrashing
      cpuPsiThreshold = 50.0;
      memPsiThreshold = 30.0;
      ioPsiThreshold = 60.0;
      systems = [ "x86_64-linux" "i686-linux" ];
      supportedFeatures = [ "kvm" "nixos-test" "big-parallel" "benchmark" ];
    };
  };
}