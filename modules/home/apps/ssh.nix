{
  flake.modules.homeManager.ssh = {
    config,
    lib,
    ...
  }: {
    programs.ssh = {
      enable = true;

      # Disable default config
      enableDefaultConfig = false;

      # Default to no package (config only)
      package = lib.mkDefault null;

      # Include legacy config
      includes = ["~/.ssh/config.legacy"];

      settings = {
        # Red Pitaya STEMlab 125-14 Gen 1
        rp-f0fa9c = {
          header = "Host rp-f0f09c rp1 rp-1 rp-gen1 red-pitaya-1 red-pitaya-gen1";
          # mDNS for now, try to replace with a mesh netwrok address or something
          HostName = "rp-f0fa9c.local";
          User = "root";
        };
        # Red Pitaya STEMlab 125-14 Z7020 PRO Gen 2
        rp-f0fe7d = {
          header = "Host rp-f0fe7d rp2 rp-2 rp-gen2 red-pitaya-2 red-pitaya-gen2";
          # mDNS for now, try to replace with a mesh netwrok address or something
          HostName = "rp-f0fe7d.local";
          User = "root";
        };
      };
    };
  };
}
