{ pkgs, ... }:

{
  # a real /lib64/ld-linux-x86-64.so.2 for programs built for other distros, such as the
  # Easy Anti-Cheat service installer, which runs outside the launcher's sandbox
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      openssl
      curl
      gnutls
      systemd
      dbus
      glib
      libgpg-error
    ];
  };
}
