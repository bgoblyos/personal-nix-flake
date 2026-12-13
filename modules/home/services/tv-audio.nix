{config, ...}: let
  # Captured here: inside the Home Manager module `config` is the HM config
  piAddress = config.vars.network.addresses."pi4-tv" or null;

  # The Pi's RTP receiver (see modules/hosts/pi4-tv/audio.nix)
  rtpPort = 46000;
in {
  # Makes the Pi TV's speakers available as audio outputs on this machine.
  # Uses the system's PipeWire, so it works on non-NixOS hosts too.
  flake.modules.homeManager."services/tv-audio" = {lib, ...}: {
    # PulseAudio-protocol sinks announced over mDNS (the Pi publishes one)
    # show up as outputs automatically. Needs avahi-daemon running.
    xdg.configFile."pipewire/pipewire.conf.d/50-zeroconf-discover.conf".text = builtins.toJSON {
      "context.modules" = [
        {
          name = "libpipewire-module-zeroconf-discover";
          args = {};
        }
      ];
    };

    # RTP output straight to the Pi: lower latency than the PulseAudio
    # tunnel, but it needs the Pi's fixed address. Audio format must match
    # the receiver.
    xdg.configFile."pipewire/pipewire.conf.d/60-pi4-tv-rtp.conf" = lib.mkIf (piAddress != null) {
      text = builtins.toJSON {
        "context.modules" = [
          {
            name = "libpipewire-module-rtp-sink";
            args = {
              "destination.ip" = piAddress;
              "destination.port" = rtpPort;
              "sess.name" = "pi4-tv";
              "audio.format" = "S16BE";
              "audio.rate" = 48000;
              "audio.channels" = 2;
              "audio.position" = ["FL" "FR"];
              "stream.props" = {
                "node.name" = "rtp-sink-pi4-tv";
                "node.description" = "TV speakers (RTP)";
              };
            };
          }
        ];
      };
    };

    warnings = lib.optional (piAddress == null) ''
      services/tv-audio: no address for pi4-tv in vars.network.addresses,
      so the RTP output to the TV is not configured.
    '';
  };
}
