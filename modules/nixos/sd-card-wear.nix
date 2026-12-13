{
  # Fewer writes for machines that run from an SD card. Not a full
  # impermanence setup: state that matters (secrets key, Bluetooth pairings,
  # Kodi's library) still lives on the card, but the constant churn goes to RAM.
  flake.modules.nixos.sd-card-wear = {lib, ...}: {
    # Logs live only in RAM and are lost on reboot
    services.journald.settings.Journal = {
      Storage = "volatile";
      RuntimeMaxUse = "64M";
    };

    # /tmp in RAM
    boot.tmp = {
      useTmpfs = true;
      tmpfsSize = "25%";
    };

    # Compressed swap in RAM instead of a swap file on the card
    zramSwap = {
      enable = true;
      memoryPercent = 50;
    };

    # Don't write crash dumps
    systemd.coredump.settings.Coredump.Storage = "none";

    # Flush the ext4 journal every 60 s instead of every 5 s. Fewer, larger
    # writes; at worst the last minute of changes is lost on a power cut, and
    # the filesystem itself stays consistent.
    fileSystems."/".options = lib.mkAfter ["commit=60"];

    # No local man pages or channels: less to write on every update
    documentation.enable = false;
    nix.channel.enable = false;
  };
}
