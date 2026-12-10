{ config
, lib
, pkgs
, ... }:

# PureDarwin release files, served straight from the bulk storage by nginx: cdn.lab004.dev/releases/<version>/.
# Zipline keeps the rest of cdn.lab004.dev. Release images are big and never change once published, so this is
# plain sendfile with range requests (resumable downloads), no app in between. Files are copied in with rsync by
# PureDarwin's tools/release/tag-release.sh, they are checked by the signed SHA256SUMS, not by this server.
let
  releasesDir = "/data/services/pd-releases";
in
{
  systemd.tmpfiles.rules = [
    # the release tool uploads as vali, nginx only reads
    "d ${releasesDir} 0755 vali users - -"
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

  # nginx reads the release folder on the zfs pool
  systemd.services.nginx.serviceConfig.ReadOnlyPaths = [ releasesDir ];
}
