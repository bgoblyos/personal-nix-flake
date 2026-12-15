# pi4-tv

Raspberry Pi 4 behind the TV: Kodi kiosk (remote: Kore), Bluetooth speaker,
PipeWire network sink. Built with nixos-raspberrypi on its pinned nixpkgs,
so the kernel, firmware and Kodi come from its binary cache.

## One-time setup (on the 2700X-PC)

1. **Builder.** Switch the 2700X-PC first. It gets aarch64 emulation and
   the nixos-raspberrypi cache (`aarch64-builder` module).

2. **Age key for the Pi.**

   ```sh
   age-keygen -o pi4-tv.agekey      # prints the public key
   ```

   Put the public key into `.sops.yaml` (`&pi4-tv`), then create the secrets:

   ```sh
   sops modules/hosts/pi4-tv/secrets.yaml
   ```

   ```yaml
   wifi_ssid: ...
   wifi_psk: ...
   kodi_web_password: ...   # Kore and the web interface log in as "kodi"
   wireguard_endpoint: home.example.org:51820   # router's address and port
   wireguard_private_key: ...                   # the Pi's WireGuard key
   wireguard_preshared_key: ...
   ```

3. **SSH host key, generated up front** so it can go into
   `vars.ssh.hostKeys` before the Pi ever boots:

   ```sh
   ssh-keygen -t ed25519 -N "" -C root@pi4-tv -f ssh_host_ed25519_key
   ```

   Add the `.pub` contents to `vars.ssh.hostKeys` as `"pi4-tv"`.

4. **Build and flash the image.**

   ```sh
   nix build .#nixosConfigurations.pi4-tv.config.system.build.sdImage
   zstdcat result/sd-image/*.img.zst | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
   ```

5. **Copy the keys onto the card** (root partition, label `NIXOS_SD`):

   ```sh
   sudo mount /dev/disk/by-label/NIXOS_SD /mnt
   sudo install -D -m 600 pi4-tv.agekey /mnt/var/lib/sops-nix/key.txt
   sudo install -D -m 600 ssh_host_ed25519_key /mnt/etc/ssh/ssh_host_ed25519_key
   sudo install -m 644 ssh_host_ed25519_key.pub /mnt/etc/ssh/ssh_host_ed25519_key.pub
   sudo umount /mnt
   ```

   Then delete the local copies, or keep the age key in your password manager.

6. Boot. Use the HDMI port next to the USB-C power socket (HDMI0: 4K60).

## Updates

```sh
nixos-rebuild switch --flake .#pi4-tv --target-host root@pi4-tv.local
```

The build runs on the 2700X-PC; only the result is copied to the Pi.

## Using it

- **Kore:** discovers the Pi over mDNS. User `kodi`, password from sops.
- **Bluetooth pairing:** Kodi → Add-ons → Bluetooth Manager. The Pi is
  pairable and discoverable only while that window is open (BlueZ also
  closes pairing after 3 minutes). Paired devices reconnect any time.
- **Network audio:** on the PCs (`services/tv-audio`) the Pi shows up as a
  PulseAudio tunnel output. The RTP output "TV speakers (RTP)" appears once
  `vars.network.addresses.pi4-tv` is set (needs a DHCP reservation).
- **LCARS screensaver:** System 47 → Settings → Download fetches its video
  loop once. It is stored on the SD card.
