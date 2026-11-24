{ config, lib, pkgs, ... }:

{
  imports = [
    ./kernel.nix
    ./zfs.nix
  ];

  boot.consoleLogLevel = 0;

  boot.tmp.useTmpfs = false;
}
