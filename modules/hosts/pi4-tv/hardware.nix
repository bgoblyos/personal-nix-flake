{inputs, ...}: let
  rpi = inputs.nixos-raspberrypi.nixosModules;
in {
  flake.modules.nixos."pi4-tv/hardware" = {modulesPath, ...}: {
    imports = [
      # Board support: vendor kernel and firmware, U-Boot, config.txt
      rpi.raspberry-pi-4.base
      rpi.raspberry-pi-4.display-vc4
      rpi.raspberry-pi-4.bluetooth
      rpi.raspberry-pi-4.wireless

      # SD card layout (FIRMWARE + NIXOS_SD partitions, first boot resize).
      # Kept in the system config so the image can be rebuilt any time with
      #   nix build .#nixosConfigurations.pi4-tv.config.system.build.sdImage
      rpi.sd-image
    ];

    # The SD image module pulls in the installer's base profile (rescue and
    # filesystem tools, ZFS support). None of that is needed on a TV box,
    # and the ZFS kernel module would have to be compiled for the Pi kernel.
    disabledModules = [(modulesPath + "/profiles/base.nix")];

    # Get the Pi OS network driver options
    hardware.raspberry-pi.wireless.brcmfmac-options.enable = true;

    # config.txt, written to the firmware partition on every switch
    hardware.raspberry-pi.config.all = {
      # Allow 4K at 60 Hz. Raises the GPU core clock, so the Pi wants a
      # heatsink. Only works on HDMI0, the port next to the USB-C power socket.
      options.hdmi_enable_4kp60 = {
        enable = true;
        value = true;
      };

      # 384 MiB of contiguous memory for the GPU and the video decoders, as
      # LibreELEC uses for 4K. (Drop to cma-256 on a 1 GB Pi.)
      dt-overlays.vc4-kms-v3d.params.cma-384.enable = true;
    };

    # Quiet console: Kodi owns tty1 anyway
    boot.consoleLogLevel = 3;
  };
}
