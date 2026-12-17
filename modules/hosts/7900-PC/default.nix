{
  inputs,
  config,
  ...
}: let
  pkgs = inputs.nixpkgs.legacyPackages.x86_64-linux;
in {
  flake.homeConfigurations."bence@7900-PC" = inputs.home-manager.lib.homeManagerConfiguration {
    inherit pkgs; # Pass instantiated pkgs
    extraSpecialArgs = {inherit inputs;};
    modules = [
      config.flake.modules.homeManager.sops
      config.flake.modules.homeManager."7900-PC/backup"
      config.flake.modules.homeManager."suites/common"
      config.flake.modules.homeManager."suites/julia"
      config.flake.modules.homeManager."services/glsa-notify"
      config.flake.modules.homeManager."services/flatpak-auto-update"
      config.flake.modules.homeManager."services/downloads-cleanup"
      config.flake.modules.homeManager."scripts/winboot"
      config.flake.modules.homeManager."scripts/scandoc"
      config.flake.modules.homeManager.ssh
      {
        targets.genericLinux.enable = true;

        home.username = "bence";
        home.homeDirectory = "/home/bence";
        home.stateVersion = "26.05";

        home.sessionVariables = {
          NH_FLAKE = "/home/bence/Code/Nix/personal-nix-flake";
        };

        local.secretsFile = ./secrets.yaml;
        local.sshHostsFile = ./ssh-hosts;
      }
    ];
  };
}
