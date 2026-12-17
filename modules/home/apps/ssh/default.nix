{
  flake.modules.homeManager.ssh = {
    config,
    lib,
    ...
  }: let
    cfg = config.local;
  in {
    options.local.sshHostsFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = lib.literalExpression "./ssh-hosts";
      description = ''
        Optional sops-encrypted ssh config fragment (binary format) with
        host-specific entries. When set, sops-nix decrypts it and it is
        included from ~/.ssh/config. When null, nothing is added.
      '';
    };

    config = {
      sops.secrets =
        {
          # Private hosts shared by every machine that imports this module
          ssh-common = {
            sopsFile = ./common-hosts;
            format = "binary";
          };
        }
        // lib.optionalAttrs (cfg.sshHostsFile != null) {
          # Private hosts for this machine only
          ssh-host = {
            sopsFile = cfg.sshHostsFile;
            format = "binary";
          };
        };

      programs.ssh = {
        enable = true;

        # Disable default config
        enableDefaultConfig = false;

        # ssh uses the first value it finds for each option, so earlier
        # includes win: host-specific, then common, then legacy.
        includes =
          lib.optional (cfg.sshHostsFile != null) config.sops.secrets.ssh-host.path
          ++ [
            config.sops.secrets.ssh-common.path
            "~/.ssh/config.legacy"
          ];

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
  };
}
