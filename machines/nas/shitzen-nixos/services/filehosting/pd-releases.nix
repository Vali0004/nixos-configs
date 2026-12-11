{ config
, lib
, pkgs
, ... }:

# PureDarwin release files, served straight from the bulk storage by nginx: cdn.lab004.dev/releases/<version>/.
# Zipline keeps the rest of cdn.lab004.dev. Release images are big and never change once published, so this is
# plain sendfile with range requests (resumable downloads), no app in between. Files are copied in with rsync by
# PureDarwin's tools/release/tag-release.sh, they are checked by the signed SHA256SUMS, not by this server.
#
# The app compatibility site lives next to it at cdn.lab004.dev/compat/: static HTML that PureDarwin's
# tools/compat/site.py writes into /data/services/pd-compat/site after the automated app tests run, with
#   site.py --db <compat db> --out /data/services/pd-compat/site --docs-url https://puredarwin.org/
# site.py swaps the folder in one step, so it can be regenerated while it's served.
let
  releasesDir = "/data/services/pd-releases";
  compatDir = "/data/services/pd-compat/site";
in
{
  systemd.tmpfiles.rules = [
    # the release tool uploads as vali, nginx only reads
    "d ${releasesDir} 0755 vali users - -"
    # site.py swaps site/ with site.new and site.old in this folder, so vali owns it
    "d /data/services/pd-compat 0755 vali users - -"
  ];

  services.nginx.virtualHosts."cdn.lab004.dev".locations."/releases/" = {
    alias = "${releasesDir}/";
    extraConfig = ''
      autoindex on;
      autoindex_exact_size off;
      sendfile on;
      tcp_nopush on;
      # a published file never changes, a new release gets a new folder
      expires 30d;
      add_header Cache-Control "public, immutable";
      types {
        application/zstd zst;
        text/plain sha256 sig;
      }
      default_type application/octet-stream;
    '';
  };

  services.nginx.virtualHosts."cdn.lab004.dev".locations."/compat/" = {
    alias = "${compatDir}/";
    extraConfig = ''
      index index.html;
      # regenerated after every test run, so browsers check back rather than keeping an old copy
      add_header Cache-Control "no-cache";
    '';
  };

  # nginx reads the release and compatibility folders on the zfs pool
  systemd.services.nginx.serviceConfig.ReadOnlyPaths = [ releasesDir ];
}
