{
  # WireGuard tunnel to the home network, for the media server
  flake.modules.nixos."pi4-tv/wireguard" = {
    config,
    lib,
    ...
  }: let
    # Public key of the WireGuard server on the home router. Not a secret,
    # but needed to identify the peer.
    # TODO: replace with the output of `wg show <interface> public-key` on the router
    serverPublicKey = "REPLACE-WITH-THE-HOME-SERVER-PUBLIC-KEY";

    # Tunnel address of the Pi, and what it may reach through the tunnel
    tunnelAddress = "192.168.151.3/32";
    allowedIPs = ["192.168.52.2/32"]; # media server
  in {
    assertions = [
      {
        # A WireGuard key is 32 bytes in base64: 43 characters and a final "="
        assertion = builtins.match "[A-Za-z0-9+/]{43}=" serverPublicKey != null;
        message = "pi4-tv: set the home WireGuard server's public key in modules/hosts/pi4-tv/wireguard.nix.";
      }
    ];

    sops = {
      secrets = {
        # "host:port" of the home router
        wireguard_endpoint = {};
        wireguard_private_key = {};
        wireguard_preshared_key = {};
      };

      # Same approach as the Wi-Fi profile: NetworkManager substitutes these
      # into the generated profile under /run (mode 0600), so the keys never
      # land in the Nix store or on the SD card
      templates."wireguard.env".content = ''
        WG_ENDPOINT=${config.sops.placeholder.wireguard_endpoint}
        WG_PRIVATE_KEY=${config.sops.placeholder.wireguard_private_key}
        WG_PRESHARED_KEY=${config.sops.placeholder.wireguard_preshared_key}
      '';
    };

    networking.networkmanager.ensureProfiles = {
      environmentFiles = [config.sops.templates."wireguard.env".path];

      profiles.wg-home = {
        connection = {
          id = "wg-home";
          type = "wireguard";
          interface-name = "wg-home";
          autoconnect = true;
        };

        wireguard.private-key = "$WG_PRIVATE_KEY";

        "wireguard-peer.${serverPublicKey}" = {
          endpoint = "$WG_ENDPOINT";
          preshared-key = "$WG_PRESHARED_KEY";
          # 0 = stored in the profile itself (not asked from an agent)
          preshared-key-flags = 0;
          # NetworkManager adds a route for each of these through the tunnel
          allowed-ips = lib.concatMapStrings (ip: "${ip};") allowedIPs;
          # The Pi sits behind NAT; keep the mapping open so the tunnel stays up
          persistent-keepalive = 25;
        };

        # Only the tunnel address and the routes above, no default route or DNS
        ipv4 = {
          method = "manual";
          address1 = tunnelAddress;
        };
        ipv6.method = "disabled";
      };
    };
  };
}
