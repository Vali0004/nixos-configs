{ lib, pkgs, ... }:

let
  # wine finds controllers through SDL2, which is sdl2-compat on top of SDL3 here.
  # GE-Proton puts its own old libxkbcommon first in the search path, SDL3 wants a newer one
  # and fails to load, which kills wine's device process and every controller with it.
  # this SDL3 names its libxkbcommon by full path so proton's copy never gets picked
  sdl-for-proton = lib.hiPrio (pkgs.runCommand "sdl-for-proton" {
    nativeBuildInputs = [ pkgs.patchelf ];
  } ''
    mkdir -p $out/lib
    cp -L ${lib.getLib pkgs.sdl3}/lib/libSDL3.so.0 ${lib.getLib pkgs.sdl2-compat}/lib/libSDL2-2.0.so.0 $out/lib/
    chmod u+w $out/lib/*
    patchelf --replace-needed libxkbcommon.so.0 ${lib.getLib pkgs.libxkbcommon}/lib/libxkbcommon.so.0 $out/lib/libSDL3.so.0
    patchelf --set-rpath $out/lib:$(patchelf --print-rpath $out/lib/libSDL2-2.0.so.0) $out/lib/libSDL2-2.0.so.0
  '');

  # what the Epic Games Launcher links against without bundling it
  appimage-run = pkgs.appimage-run.override {
    extraPkgs = pkgs: with pkgs; [
      sdl-for-proton
      libgpg-error
      # wine's schannel (windows tls) is gnutls from the host, GE-Proton has none
      gnutls
      
      e2fsprogs # libcom_err
      gmp
      fribidi
      harfbuzz
      expat
      libgbm
      libdrm
      libpulseaudio
      alsa-lib
      wayland
    ];
  };

  # the launcher updates itself by renaming its own AppImage through the temp dir.
  # the sandbox binds /tmp and /home as separate mounts, so that rename fails with EXDEV
  # and the update never lands. a temp dir under home is on the same mount
  appimage-run-epic = pkgs.writeShellScriptBin "appimage-run" ''
    case "$*" in
      *EpicGamesLauncher*)
        export TMPDIR="''${XDG_CACHE_HOME:-$HOME/.cache}/epic-games-launcher-tmp"
        ${pkgs.coreutils}/bin/mkdir -p "$TMPDIR"
        ;;
    esac
    exec ${lib.getExe appimage-run} "$@"
  '';
in
{
  # AppImages (the Epic Games Launcher) run through appimage-run, and binfmt lets them start directly
  programs.appimage = {
    enable = true;
    binfmt = true;
    package = appimage-run-epic;
  };
}
