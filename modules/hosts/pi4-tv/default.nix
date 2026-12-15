{
  config,
  inputs,
  ...
}: let
  nixos = config.flake.modules.nixos;
in {
  # Raspberry Pi 4 driving the TV: Kodi kiosk, Bluetooth and network speaker.
  # Built with nixos-raspberrypi's nixosSystem, which by default uses that
  # flake's own nixpkgs (stable) so the kernel and Kodi come from its cache.
  flake.nixosConfigurations.pi4-tv = inputs.nixos-raspberrypi.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.sops-nix.nixosModules.sops

      nixos."pi4-tv/hardware"
      nixos."pi4-tv/configuration"
      nixos."pi4-tv/audio"
      nixos."pi4-tv/kodi"
      nixos."pi4-tv/wireguard"

      nixos.kodi-kiosk
      nixos.sd-card-wear
      nixos.lan-hosts
    ];
  };
}
