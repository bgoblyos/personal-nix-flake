{
  flake.modules.nixos."pi4-tv/kodi" = {
    config,
    lib,
    pkgs,
    nixos-raspberrypi,
    ...
  }: let
    # Raspberry Pi-patched Kodi (GBM, hardware H.264/HEVC decoding) taken
    # directly from nixos-raspberrypi's package set, i.e. exactly what its
    # binary cache provides
    kodi = nixos-raspberrypi.packages.${pkgs.stdenv.hostPlatform.system}.kodi-gbm;

    addons = kodiPackages: [
      # Really Slick Screensavers: Fieldlines, Flux, Lorenz Attractor, ...
      (kodiPackages.callPackage ./_kodi-addons/rsxs.nix {})
      # System 47, the LCARS screensaver
      (kodiPackages.callPackage ./_kodi-addons/system47.nix {})
      # Pair Bluetooth devices from Kodi
      kodiPackages.bluetooth-manager
    ];

    # Kodi disables add-ons it didn't install itself, so enable all of them,
    # dependencies included. The rsxs package holds several add-ons.
    addonIds =
      lib.concatMap (addon: addon.kodiAddonIds or [addon.namespace])
      (kodi.packages.requiredKodiAddons (addons kodi.packages));
  in {
    local.kodiKiosk = {
      enable = true;
      package = kodi.withPackages addons;
      enableAddons = addonIds;

      settings = {
        # Remote control with Kore: web server and JSON-RPC from the LAN,
        # announced over mDNS so Kore finds the Pi on its own
        "services.webserver" = true;
        "services.webserverport" = 8080;
        "services.webserverusername" = "kodi";
        "services.webserverauthentication" = true;
        "services.esenabled" = true;
        "services.esallinterfaces" = true;
        "services.zeroconf" = true;

        # Render the GUI at 1080p on the 4K output: smooth on the Pi's GPU,
        # while videos still play at the TV's full resolution
        "videoscreen.limitguisize" = 3;

        # Off: switching display modes at playback start fails a CMA
        # allocation on this kernel/firmware and crashes Kodi
        "videoplayer.adjustrefreshrate" = 0;

        # Video through the Pi's hardware decoders (DRM PRIME), with the
        # decoded frames shown directly on a display plane. The default
        # (software decoding, frames drawn by the GPU via EGL) crashed with
        # a V3D MMU fault. These are hidden settings in Kodi's settings
        # files; they are seeded into guisettings.xml before Kodi starts.
        "videoplayer.useprimedecoder" = true;
        "videoplayer.useprimedecoderforhw" = true;
        "videoplayer.useprimerenderer" = 0; # 0 = Direct To Plane, 1 = EGL

        "screensaver.mode" = "screensaver.rsxs.flux";
        "screensaver.time" = 5;
      };

      secretSettings."services.webserverpassword" = config.sops.secrets.kodi_web_password.path;

      # System 47 plays a video loop. Use a local file (option 1) instead of
      # YouTube, which would need the YouTube add-on and API keys. The file is
      # fetched with the add-on's "Download" button in its settings.
      addonSettings."screensaver.system47".Playlist = 1;
    };

    sops.secrets.kodi_web_password.owner = config.local.kodiKiosk.user;
  };
}
