{ lib
, ... }:

let
  # Upstream link that actually has internet. The laptop is always on Wi-Fi.
  sharedInternetDevice = "wlan0";
  # USB gigabit NIC. Since `usePredictableInterfaceNames` is off and the laptop
  # has no built-in ethernet, it is simply eth0. It comes and goes with the USB
  # port, so dnsmasq is tied to the device unit below.
  bindingDevice = "eth0";

  serverAddress = "192.168.67.1";
  prefixLength = 24;
in {
  services.dnsmasq = {
    enable = true;
    resolveLocalQueries = false;
    settings = {
      bind-interfaces = true;

      interface = [ bindingDevice ];
      listen-address = [ serverAddress ];

      dhcp-authoritative = true;
      dhcp-range = [ "192.168.67.100,192.168.67.200,12h" ];

      dhcp-option = [
        # Hand ourselves out as the gateway and resolver.
        "option:router,${serverAddress}"
        "option:dns-server,${serverAddress}"
      ];

      # Resolve for clients ourselves instead of relying on whatever the
      # upstream network hands us, which is often a captive portal resolver.
      no-resolv = true;
      server = [ "1.1.1.1" "8.8.8.8" ];

      log-dhcp = true;
    };
  };

  # The adapter is hot-pluggable, so don't let a missing device fail the boot
  # and do come back up when it is plugged in again.
  systemd.services.dnsmasq = let
    device = "sys-subsystem-net-devices-${bindingDevice}.device";
  in {
    after = [ device ];
    bindsTo = [ device ];
    wantedBy = [ device ];
  };

  networking = {
    interfaces.${bindingDevice} = {
      useDHCP = false;
      ipv4.addresses = [{
        address = serverAddress;
        inherit prefixLength;
      }];
    };

    nat = {
      enable = true;
      externalInterface = sharedInternetDevice;
      internalInterfaces = [ bindingDevice ];
    };

    firewall = {
      enable = true;
      trustedInterfaces = [ bindingDevice ];
      # Wi-Fi upstreams with asymmetric routing trip strict reverse path checks.
      checkReversePath = lib.mkForce "loose";
    };
  };
}
