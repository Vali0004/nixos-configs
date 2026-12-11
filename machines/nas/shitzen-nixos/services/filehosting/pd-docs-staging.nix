{ config
, lib
, pkgs
, ... }:

# A public preview of the PureDarwin docs site before a release: staging.lab004.dev serves the staging-docs branch of
# PureDarwin/puredarwin.github.io, built the same way the live site is (nix build .#book), at the root of its own host
# so the site's absolute links work as they will on puredarwin.org.
#
# A timer rebuilds it every 10 minutes. The build runs in the nix sandbox and its result is an out-link, so a new
# build replaces the old one in one step and the out-link keeps it from being garbage collected. A failed build leaves
# the last good one in place.
#
# It is a preview, not the site: search engines are told to stay away, and every page gets a banner saying so.
let
  stagingDir = "/data/services/pd-docs-staging";
  current = "${stagingDir}/current";
  flakeRef = "git+https://github.com/PureDarwin/puredarwin.github.io?ref=staging-docs";
  # the top one sits in the page flow, so it's read first without covering the navigation
  topBanner = ''<div style="padding:8px 12px;background:#b45309;color:#fff;font:15px/1.4 sans-serif;text-align:center"><strong>Staging preview.</strong> PureDarwin 2026.12 is not released yet: the announcement, downloads and links here may change or not work until it is.</div>'';
  banner = ''<div style="position:fixed;bottom:0;left:0;right:0;z-index:9999;padding:6px 12px;background:#b45309;color:#fff;font:14px/1.4 sans-serif;text-align:center">Staging preview of puredarwin.org: not released yet, content may change. Feedback welcome on GitHub.</div>'';
in
{
  systemd.tmpfiles.rules = [
    # the rebuild runs as vali and owns the out-link, nginx only reads
    "d ${stagingDir} 0755 vali users - -"
  ];

  systemd.services.pd-docs-staging = {
    description = "Rebuild the PureDarwin docs staging preview from the staging-docs branch";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = [ config.nix.package pkgs.git ];
    serviceConfig = {
      Type = "oneshot";
      User = "vali";
      Group = "users";
      # --refresh so the branch is fetched every time rather than from the flake cache
      ExecStart = "${config.nix.package}/bin/nix build --refresh --no-write-lock-file --out-link ${current} ${flakeRef}#book";
      TimeoutStartSec = "30min";
    };
  };

  systemd.timers.pd-docs-staging = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      OnUnitActiveSec = "10min";
    };
  };

  services.nginx.virtualHosts."staging.lab004.dev" = {
    enableACME = true;
    forceSSL = true;
    # current is a symlink into the nix store, nginx follows it on every request
    root = current;
    extraConfig = ''
      index index.html;
      add_header X-Robots-Tag "noindex, nofollow" always;
      add_header Cache-Control "no-cache" always;
    '';
    locations."= /robots.txt".extraConfig = ''
      default_type text/plain;
      return 200 "User-agent: *\nDisallow: /\n";
    '';
    locations."/".extraConfig = ''
      try_files $uri $uri/ =404;
      sub_filter_once on;
      # the front page's body has a class, the mdBook pages' doesn't
      sub_filter '<body>' '<body>${topBanner}';
      sub_filter '<body class="font-sans">' '<body class="font-sans">${topBanner}';
      sub_filter_types text/html;
      sub_filter '</body>' '${banner}</body>';
    '';
  };
}
