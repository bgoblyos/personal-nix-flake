{config, ...}: let
  # Captured here: inside the NixOS module `config` is the NixOS config
  sshKeys = builtins.attrValues config.vars.ssh.userKeys;
in {
  flake.modules.nixos."pi4-tv/configuration" = {
    config,
    lib,
    pkgs,
    ...
  }: {
    networking.hostName = "pi4-tv";

    time.timeZone = "Europe/Budapest";
    i18n.defaultLocale = "en_US.UTF-8";
    console.keyMap = "hu";

    nix.settings.experimental-features = ["flakes" "nix-command"];
    # Keep the store small; old generations are only kept for rollbacks
    nix.gc = {
      automatic = true;
      dates = "monthly";
      options = "--delete-older-than 30d";
    };
    boot.loader.generic-extlinux-compatible.configurationLimit = 5;

    # --- Remote access -------------------------------------------------------
    # Key-only SSH. Root login is what `nixos-rebuild --target-host` uses to
    # deploy from the 2700X-PC; `bence` is for poking around.
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "prohibit-password";
      };
    };
    users.users.root.openssh.authorizedKeys.keys = sshKeys;
    users.users.bence = {
      isNormalUser = true;
      description = "Bence";
      extraGroups = ["wheel"];
      openssh.authorizedKeys.keys = sshKeys;
    };
    # bence has no password on this machine
    security.sudo.wheelNeedsPassword = false;

    assertions = [
      {
        assertion = sshKeys != [];
        message = "pi4-tv: vars.ssh.userKeys is empty, the Pi would be unreachable over SSH.";
      }
    ];

    # mDNS: pi4-tv.local, Kore's discovery of Kodi, and the announcement of
    # the PulseAudio network sink. Processes of the kodi user (Kodi itself,
    # PipeWire) publish their own services, hence userServices.
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
      settings.publish = {
        disable-publishing = false;
        publish-addresses = true;
        disable-user-service-publishing = false;
      };
    };

    # --- Secrets -------------------------------------------------------------
    sops = {
      defaultSopsFile = ./secrets.yaml;
      # The Pi's own age key, copied onto the SD card before the first boot.
      # Don't derive one from the SSH host key.
      age = {
        keyFile = "/var/lib/sops-nix/key.txt";
        sshKeyPaths = [];
      };
      gnupg.sshKeyPaths = [];

      secrets = {
        wifi_ssid = {};
        wifi_psk = {};
      };

      # Environment file for NetworkManager's profile generator, so neither
      # the SSID nor the password ends up in the (world-readable) Nix store
      templates."wifi.env".content = ''
        WIFI_SSID=${config.sops.placeholder.wifi_ssid}
        WIFI_PSK=${config.sops.placeholder.wifi_psk}
      '';
    };

    # --- Network -------------------------------------------------------------
    networking.networkmanager = {
      enable = true;
      # Power saving causes stutter in streams and laggy remote control
      wifi.powersave = false;

      # Profiles are rendered into /run (RAM) at boot, with the variables
      # substituted from the sops template above
      ensureProfiles = {
        environmentFiles = [config.sops.templates."wifi.env".path];
        profiles.home-wifi = {
          connection = {
            id = "home-wifi";
            type = "wifi";
            autoconnect = true;
          };
          wifi = {
            mode = "infrastructure";
            ssid = "$WIFI_SSID";
          };
          wifi-security = {
            # WPA3-SAE personal only
            key-mgmt = "sae";
            psk = "$WIFI_PSK";
          };
          ipv4.method = "auto";
          ipv6.method = "auto";
        };
      };
    };

    # Wireless regulatory domain (same as the other machines)
    hardware.wirelessRegulatoryDatabase = true;
    boot.extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom="HU"
    '';

    # (vcgencmd for temperatures/throttling comes with the board module)
    environment.systemPackages = [pkgs.htop];

    # The release of the first install. The image is built from this flake,
    # i.e. from nixos-raspberrypi's nixpkgs.
    system.stateVersion = "26.11";
  };
}
