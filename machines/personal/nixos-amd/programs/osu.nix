{ ... }:

{
  # osu! maps, skins, replays and osu:// links, ahead of the entries osu-winello left in ~/.local/share/applications
  xdg.mime.defaultApplications = {
    "application/x-osu-beatmap-archive" = "osu-stable.desktop";
    "application/x-osu-skin-archive" = "osu-stable.desktop";
    "application/x-osu-replay" = "osu-stable.desktop";
    "x-scheme-handler/osu" = "osu-stable.desktop";
  };
}
