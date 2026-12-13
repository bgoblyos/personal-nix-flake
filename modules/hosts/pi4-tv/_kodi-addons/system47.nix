# System 47, a Star Trek LCARS screensaver (plays a video loop).
# Plain package file: import-tree skips paths starting with an underscore.
{
  lib,
  buildKodiAddon,
  callPackage,
  fetchFromGitHub,
  six,
  kodi-six,
  requests,
}:
buildKodiAddon rec {
  pname = "screensaver-system47";
  namespace = "screensaver.system47";
  version = "3.0.0";

  # The author's monorepo; fetch only this add-on's directory
  src = fetchFromGitHub {
    owner = "Lunatixz";
    repo = "KODI_Addons";
    rev = "4ed98418a85719cb32b8aa16337632cf39797b87";
    sparseCheckout = [namespace];
    hash = "sha256-MG7NFKKkbMvP4Q+YTlSJ81xCYf060HkIkBEc8tmtHBQ=";
  };

  propagatedBuildInputs = [
    six
    kodi-six
    # Used by the "Download" action that fetches the local video file
    requests
    (callPackage ./beautifulsoup4.nix {})
  ];

  meta = {
    description = "System 47 - Star Trek LCARS screensaver for Kodi";
    homepage = "https://github.com/Lunatixz/KODI_Addons/tree/master/screensaver.system47";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.all;
  };
}
