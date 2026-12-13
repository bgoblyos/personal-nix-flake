{
  # Lets an x86_64 machine build and deploy the Raspberry Pi configuration
  flake.modules.nixos.aarch64-builder = {...}: {
    # Build aarch64 derivations through QEMU user-mode emulation. Slow, but
    # only the few things that aren't in a binary cache get built this way.
    boot.binfmt.emulatedSystems = ["aarch64-linux"];

    # Prebuilt Raspberry Pi kernel, firmware and Kodi from nixos-raspberrypi
    nix.settings = {
      extra-substituters = ["https://nixos-raspberrypi.cachix.org"];
      extra-trusted-public-keys = [
        "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
      ];
    };
  };
}
