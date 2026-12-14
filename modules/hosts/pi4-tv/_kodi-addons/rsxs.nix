# Kodi port of the Really Slick Screensavers. Plain package file (not a
# flake-parts module): import-tree skips paths starting with an underscore.
{
  lib,
  rel,
  buildKodiBinaryAddon,
  fetchFromGitHub,
  pkg-config,
  bzip2,
  libGL,
}: let
  # biof is disabled upstream. On OpenGL ES 2-only systems euphoria,
  # hyperspace, matrixview, microcosm and plasma are skipped too; the Pi 4
  # does OpenGL ES 3.1, so they are built.
  savers = [
    "busyspheres"
    "colorfire"
    "cyclone"
    "drempels"
    "euphoria"
    "feedback"
    "fieldlines"
    "flocks"
    "flux"
    "helios"
    "hufosmoke"
    "hufotunnel"
    "hyperspace"
    "lattice"
    "lorenz"
    "matrixview"
    "microcosm"
    "plasma"
    "skyrocket"
    "solarwinds"
    "spirographx"
    "sundancer2"
  ];
  addonIds = map (saver: "screensaver.rsxs.${saver}") savers;
in
  assert lib.assertMsg (rel == "Omega") "rsxs.nix is pinned to the Kodi 21 (Omega) branch; update it for Kodi ${rel}";
    buildKodiBinaryAddon rec {
      pname = "screensavers-rsxs";
      # One representative id; the package installs all of `addonIds`
      namespace = "screensaver.rsxs.flux";
      version = "21.1.2";

      src = fetchFromGitHub {
        owner = "xbmc";
        repo = "screensavers.rsxs";
        rev = "${version}-Omega";
        hash = "sha256-jNYpXVmnwMpV5h3mZb+sRHVnbbDG5yP1B9Qrs3u6NdQ=";
      };

      extraNativeBuildInputs = [pkg-config];
      extraBuildInputs = [bzip2 libGL];
      extraCMakeFlags = [
        # Kodi's GBM build renders with OpenGL ES; the add-ons must match
        "-DAPP_RENDER_SYSTEM=gles"
        # The bundled helper libraries (Implicit, Rgbhsl, rsMath) declare
        # cmake_minimum_required(VERSION 3.0), which CMake 4 refuses
        "-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
      ];

      # The builder links the shared library next to addon.xml only for
      # `namespace`; do it for every screensaver in the package
      extraInstallPhase = ''
        for id in ${toString addonIds}; do
          for lib in $out/lib/addons/$id/$id.so*; do
            if [ -e "$lib" ]; then
              ln -sf "$lib" "$out/share/kodi/addons/$id/"
            fi
          done
        done
      '';

      passthru.kodiAddonIds = addonIds;

      meta = {
        description = "Really Slick Screensavers for Kodi";
        homepage = "https://github.com/xbmc/screensavers.rsxs";
        license = lib.licenses.gpl2Plus;
        platforms = lib.platforms.linux;
      };
    }
