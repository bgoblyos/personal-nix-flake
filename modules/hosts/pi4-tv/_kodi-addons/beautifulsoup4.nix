# script.module.beautifulsoup4 isn't packaged in nixpkgs. Rather than fetching
# the Kodi repository's copy, wrap nixpkgs' BeautifulSoup (built for Kodi's
# Python) as a Kodi Python module add-on.
{
  kodi,
  toKodiAddon,
  addonDir,
  runCommand,
}: let
  python = kodi.pythonPackages;
  namespace = "script.module.beautifulsoup4";
  inherit (python.beautifulsoup4) version;

  # bs4 together with its own dependencies (soupsieve, ...)
  pythonEnv = python.python.withPackages (ps: [ps.beautifulsoup4]);
in
  toKodiAddon (runCommand "kodi-${namespace}-${version}" {
      inherit namespace version;
      # The Kodi wrapper adds <addon>/lib to PYTHONPATH
      passthru.pythonPath = "lib";
    } ''
      dir=$out${addonDir}/${namespace}
      mkdir -p $dir
      ln -s ${pythonEnv}/${python.python.sitePackages} $dir/lib

      cat > $dir/addon.xml <<EOF
      <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
      <addon id="${namespace}" name="BeautifulSoup4" version="${version}" provider-name="nixpkgs">
        <requires>
          <import addon="xbmc.python" version="3.0.0"/>
        </requires>
        <extension point="xbmc.python.module" library="lib"/>
        <extension point="xbmc.addon.metadata">
          <platform>all</platform>
          <summary lang="en_GB">BeautifulSoup4 from nixpkgs</summary>
        </extension>
      </addon>
      EOF
    '')
