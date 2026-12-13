{lib, ...}: {
  # Fixed LAN addresses (DHCP reservations on the router). Only needed where
  # a peer has to be addressed by IP, e.g. PipeWire's RTP sender.
  options.vars.network.addresses = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = {};
    description = "Reserved LAN IPv4 addresses, keyed by host name.";
  };

  config.vars.network.addresses = {
    # TODO: reserve an address for the Pi on the router, then set it here
    # "pi4-tv" = "192.168.1.50";
  };
}
