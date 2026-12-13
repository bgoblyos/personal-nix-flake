{config, ...}: let
  # Captured here: inside the NixOS module `config` is the NixOS config
  hostKeys = config.vars.ssh.hostKeys;
in {
  # Finding and trusting the other machines on the LAN
  flake.modules.nixos.lan-hosts = {lib, ...}: {
    # mDNS: resolve <host>.local (e.g. pi4-tv.local) and discover network
    # services such as PipeWire/PulseAudio sinks
    services.avahi = {
      enable = true;
      nssmdns4 = true;
    };

    # Trust the known host keys of our own machines, by name and by .local name
    programs.ssh.knownHosts =
      lib.mapAttrs (name: key: {
        publicKey = key;
        extraHostNames = ["${name}.local"];
      })
      hostKeys;
  };
}
