{
  description = "Personal Nix Flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:denful/import-tree";

    # Raspberry Pi bootloader, vendor kernel/firmware and RPi-optimised
    # packages (Kodi + FFmpeg with hardware video decoding).
    # Intentionally does NOT follow our nixpkgs: its binary cache is built
    # against its own pinned (stable) nixpkgs, and the Pi uses that one.
    nixos-raspberrypi.url = "github:nvmd/nixos-raspberrypi/develop";
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;}
    (inputs.import-tree ./modules);
}
