{
  config,
  inputs,
  ...
}: {
  #Ryzen 2700X-based workstation
  flake.nixosConfigurations."2700X-PC" = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit inputs;};
    modules = [
      inputs.home-manager.nixosModules.home-manager
      config.flake.modules.nixos."2700X-PC/configuration"
      config.flake.modules.nixos."2700X-PC/hardware"
      config.flake.modules.nixos."2700X-PC/mounts"
      config.flake.modules.nixos.gpg
      config.flake.modules.nixos.kvm
      config.flake.modules.nixos.plasma
      config.flake.modules.nixos.nvidia
      config.flake.modules.nixos.syncthing
      config.flake.modules.nixos.containers
      config.flake.modules.nixos.sdr
      config.flake.modules.nixos.steam
      config.flake.modules.nixos.steam-frame
      config.flake.modules.nixos.aarch64-builder
      config.flake.modules.nixos.lan-hosts
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = {inherit inputs;};

        # Home Manager modules belong inside user imports
        home-manager.users.bence = {
          imports = [
            inputs.nix-index-database.homeModules.nix-index
            config.flake.modules.homeManager.sops
            config.flake.modules.homeManager."2700X-PC/backup"
            config.flake.modules.homeManager."suites/common"
            config.flake.modules.homeManager."suites/julia"
            config.flake.modules.homeManager."services/flatpak-auto-update"
            config.flake.modules.homeManager."services/downloads-cleanup"
            config.flake.modules.homeManager.solaar
            config.flake.modules.homeManager.protonmail-bridge
            config.flake.modules.homeManager.libreoffice
            config.flake.modules.homeManager."services/tv-audio"
            config.flake.modules.homeManager.ssh
            ({pkgs, ...}: {
              # Set up local secret
              local.secretsFile = ./secrets.yaml;

              # Custom host-specific SSH config
              local.sshHostsFile = ./ssh-hosts;

              home = {
                sessionVariables = {
                  NH_FLAKE = "/etc/nixos";
                };

                stateVersion = "26.05";
                homeDirectory = "/home/bence";
                # TODO: break these into flakes
                packages = with pkgs; [
                  thunderbird
                  librewolf
                  keepassxc
                  uv
                  kicad
                  yt-dlp
                  mpv
                ];
              };
            })
          ];
        };
      }
    ];
  };
}
