self: super: {
  srbminer-multi = self.callPackage pkgs/srbminer-multi {};
  ankerctl = self.callPackage pkgs/ankerctl {};
  beammp-launcher = self.callPackage pkgs/beammp-launcher {};
  cors-anywhere = self.callPackage pkgs/cors-anywhere {};
  darling = self.callPackage pkgs/darling {};
  dmemcg-booster = self.callPackage pkgs/dmemcg-booster {};
  dnspy = self.callPackage pkgs/dnspy {};
  dwmblocks-battery = self.callPackage pkgs/dwmblocks/battery {};
  dwmblocks-cpu = self.callPackage pkgs/dwmblocks/cpu {};
  dwmblocks-memory = self.callPackage pkgs/dwmblocks/memory {};
  dwmblocks-network = self.callPackage pkgs/dwmblocks/network {};
  dwmblocks-playerctl = self.callPackage pkgs/dwmblocks/playerctl {};
  gemini-task-bridge = self.callPackage pkgs/gemini-task-bridge {};
  gravity-well = self.callPackage pkgs/gravity-well {};
  ida-pro = self.callPackage pkgs/ida-pro {};
  jlink = self.callPackage pkgs/nordic/jlink {};
  kursu-dev-status = self.callPackage pkgs/kursu-dev-status {};
  metrics-library = self.callPackage pkgs/metrics-library {};
  metrics-discovery = self.callPackage pkgs/metrics-discovery {};
  unitrace = self.callPackage pkgs/unitrace {};
  nrf-studio = self.callPackage pkgs/nordic {};
  nrf-util = self.callPackage pkgs/nordic/nrfutil {};
  onthespot = self.callPackage pkgs/onthespot {};
  osu-base = self.callPackage pkgs/osu {
    osu-mime = self.nixGaming.osu-mime;
    wine-discord-ipc-bridge = self.nixGaming.wine-discord-ipc-bridge;
    proton-osu-bin = self.nixGaming.proton-osu-bin;
  };
  osu-stable = self.osu-base;
  osu-gatari = self.osu-base.override {
    desktopName = "osu!gatari";
    pname = "osu-gatari";
    launchArgs = "-devserver gatari.pw";
    # the same install as osu-stable, which opens the files
    handlesFiles = false;
  };
  patreon-dl-gui = self.callPackage pkgs/patreon-dl-gui {};
  routerd = self.callPackage pkgs/routerd {};
  rtorrent-exporter = self.callPackage pkgs/rtorrent-exporter {};
  searxng-mcp = self.callPackage pkgs/searxng-mcp {};
  shim = self.callPackage pkgs/shim {};
  surfboard-hnap-exporter = self.callPackage pkgs/surfboard-hnap-exporter {};
  syncplay-clever = self.callPackage pkgs/syncplay-clever {};
  xwinwrap-gif = self.callPackage pkgs/xwinwrap {};
  xdg-desktop-portal-x11-screenshot = self.callPackage pkgs/x11-screenshot-portal {};
}
