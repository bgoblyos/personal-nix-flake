{
  flake.modules.nixos."pi4-tv/audio" = {pkgs, ...}: let
    # Must match the senders, see modules/home/services/tv-audio.nix
    rtpPort = 46000;
    pulsePort = 4713;
  in {
    # PipeWire runs in the kodi user's session; Kodi, Bluetooth and network
    # streams all mix into the 3.5 mm jack
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;

      wireplumber.extraConfig = {
        # The speakers hang off the headphone jack, so hide the HDMI outputs
        # and make the jack the default sink
        "50-pi-outputs" = {
          "monitor.alsa.rules" = [
            {
              # HDMI audio devices: alsa_card.platform-fef00700.hdmi and the
              # second port's counterpart
              matches = [{"device.name" = "~alsa_card.*hdmi.*";}];
              actions.update-props."device.disabled" = true;
            }
            {
              # The 3.5 mm jack (bcm2835 audio, reached through the firmware
              # mailbox): alsa_output.platform-fe00b840.mailbox.stereo-fallback
              matches = [{"node.name" = "~alsa_output.*mailbox.*";}];
              actions.update-props = {
                # Preferred over any other output, should one ever appear
                "priority.session" = 2000;
                "priority.driver" = 2000;
                # Keep it open: the analogue output pops whenever the sink
                # is suspended and resumed
                "session.suspend-timeout-seconds" = 0;
              };
            }
          ];
        };

        # New outputs start at full volume instead of WirePlumber's 40%
        # (-24 dB). The listening volume is set on the speakers' amplifier,
        # which also gives the best signal-to-noise ratio from the jack.
        # Volumes already saved for an output are kept.
        "50-default-volume" = {
          "wireplumber.settings"."device.routes.default-sink-volume" = 1.0;
        };

        # Bluetooth speaker mode. Only the A2DP sink role: no headset/call
        # profiles, so phones always stream in music quality.
        "50-bluetooth-speaker" = {
          "monitor.bluez.properties"."bluez5.roles" = ["a2dp_sink"];
        };
      };

      # Network sink 1: PulseAudio protocol over TCP, announced over mDNS.
      # Any PipeWire or PulseAudio machine on the LAN sees the Pi as an output.
      extraConfig.pipewire-pulse."50-network-sink" = {
        # Replaces the default address list, so the local socket stays listed
        "pulse.properties"."server.address" = [
          "unix:native"
          {
            address = "tcp:${toString pulsePort}";
            "client.access" = "allowed";
          }
        ];
        "pulse.cmd" = [
          {
            cmd = "load-module";
            args = "module-zeroconf-publish";
          }
        ];
      };

      # Network sink 2: plain RTP on a fixed port (PipeWire senders only).
      # Lower latency than the TCP tunnel; senders address the Pi by IP.
      extraConfig.pipewire."50-rtp-receiver"."context.modules" = [
        {
          name = "libpipewire-module-rtp-source";
          args = {
            # Unicast to this machine rather than the default multicast group:
            # multicast over Wi-Fi is sent at the lowest rate and drops a lot
            "source.ip" = "0.0.0.0";
            "source.port" = rtpPort;
            # Accept whichever machine is currently sending
            "sess.ignore-ssrc" = true;
            # Pause the stream while nothing is received, instead of keeping
            # it (and the output it is linked to) running all the time
            "stream.may-pause" = true;
            "sess.latency.msec" = 100;
            "audio.format" = "S16BE";
            "audio.rate" = 48000;
            "audio.channels" = 2;
            "audio.position" = ["FL" "FR"];
            "stream.props" = {
              "node.name" = "rtp-receiver";
              "node.description" = "Network audio (RTP)";
            };
          };
        }
      ];
    };

    networking.firewall = {
      allowedTCPPorts = [pulsePort];
      allowedUDPPorts = [rtpPort];
    };

    # --- Bluetooth -----------------------------------------------------------
    # Pairing is only possible while Kodi's Bluetooth Manager window is open:
    # the add-on registers its (auto-accepting) pairing agent and makes the Pi
    # pairable and discoverable only for that time. Without an agent BlueZ
    # refuses to pair. The timeouts below close the window even if the
    # add-on fails to.
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings.General = {
        # Show up as a loudspeaker (Audio/Video major class, audio service)
        Class = "0x240414";
        DiscoverableTimeout = 180;
        PairableTimeout = 180;
        AlwaysPairable = false;
        # Don't let an unknown device silently re-pair over an existing bond
        JustWorksRepairing = "never";
      };
    };

    # The adapter comes up pairable; close that right after boot
    systemd.services.bluetooth-lockdown = {
      description = "Disable Bluetooth pairing and discovery after boot";
      after = ["bluetooth.service"];
      requires = ["bluetooth.service"];
      wantedBy = ["bluetooth.target"];
      serviceConfig.Type = "oneshot";
      path = [pkgs.bluez];
      script = ''
        # The controller shows up a moment after bluetoothd starts
        for _ in $(seq 30); do
          if bluetoothctl show | grep -q '^Controller'; then
            break
          fi
          sleep 1
        done
        bluetoothctl pairable off
        bluetoothctl discoverable off
      '';
    };
  };
}
