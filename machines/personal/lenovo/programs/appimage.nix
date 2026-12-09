{ pkgs, ... }:

{
  # AppImages (the Epic Games Launcher) run through appimage-run, and binfmt lets them start directly
  programs.appimage = {
    enable = true;
    binfmt = true;
    # what the Epic Games Launcher links against without bundling it
    package = pkgs.appimage-run.override {
      extraPkgs = pkgs: with pkgs; [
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
  };
}
