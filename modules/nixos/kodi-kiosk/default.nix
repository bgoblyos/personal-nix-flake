{
  # Kodi as the only thing on the screen: started at boot on tty1 without a
  # display server (Kodi's own GBM/KMS backend), with declaratively managed
  # settings and add-ons, and an optional RAM-backed cache.
  flake.modules.nixos.kodi-kiosk = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.local.kodiKiosk;
    user = config.users.users.${cfg.user};
    settingValue = with lib.types; oneOf [bool int str];

    # tmpfs for Kodi's temp files (incl. kodi.log) and thumbnail cache
    volatileDir = "/var/cache/kodi";

    declareTool = pkgs.writeScript "kodi-declare" ''
      #!${lib.getExe pkgs.python3}
      ${builtins.readFile ./kodi_declare.py}
    '';

    # Everything the helper script needs to know, generated from the options
    spec = pkgs.writeText "kodi-declare.json" (builtins.toJSON {
      inherit (cfg) settings secretSettings addonSettings peripheralSettings enableAddons;
      jsonrpcPort = 9090;
    });

    webserverPort = cfg.settings."services.webserverport" or 8080;
  in {
    options.local.kodiKiosk = {
      enable = lib.mkEnableOption "Kodi started at boot as a full-screen kiosk";

      package = lib.mkOption {
        type = lib.types.package;
        description = "Kodi package (usually `kodi-gbm.withPackages ...`).";
      };

      user = lib.mkOption {
        type = lib.types.str;
        default = "kodi";
        description = "Account Kodi runs as. It is created by this module.";
      };

      uid = lib.mkOption {
        type = lib.types.int;
        default = 1100;
        description = "Fixed UID, needed to give the cache tmpfs the right owner.";
      };

      extraArgs = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        # Play through PipeWire, so Kodi shares the sound card with Bluetooth
        # and network audio instead of locking it. Kodi's native PipeWire
        # backend: through the PulseAudio compatibility layer, Kodi's audio
        # engine got stuck when switching audio tracks.
        default = ["--audio-backend=pipewire"];
        description = "Extra command line arguments for Kodi.";
      };

      settings = lib.mkOption {
        type = lib.types.attrsOf settingValue;
        default = {};
        example = {"screensaver.time" = 5;};
        description = ''
          Kodi settings (ids as in guisettings.xml) enforced on every start.
          Settings not listed here can still be changed in the GUI.
        '';
      };

      secretSettings = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = {};
        description = "Like `settings`, but the value is read from the given file at runtime.";
      };

      addonSettings = lib.mkOption {
        type = lib.types.attrsOf (lib.types.attrsOf settingValue);
        default = {};
        description = "Add-on settings, keyed by add-on id, enforced on every start.";
      };

      peripheralSettings = lib.mkOption {
        type = lib.types.attrsOf (lib.types.attrsOf settingValue);
        default = {};
        example = {cec.cec_wake_screensaver = false;};
        description = ''
          Peripheral settings (system/peripherals.xml ids), keyed by bus, e.g.
          `cec` for the HDMI-CEC adapter. Applied on every start to each
          `userdata/peripheral_data/<bus>_*.xml` file Kodi has written; enum
          options take the number of their label. Kodi creates the file when
          it first detects the device, so on a fresh install the values apply
          from the second start.
        '';
      };

      enableAddons = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = ''
          Add-on ids to enable. Kodi disables add-ons it did not install itself,
          which includes everything added through `withPackages`.
        '';
      };

      volatileCache = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Keep temp files, logs and thumbnails in RAM. The library database stays on disk.";
        };
        size = lib.mkOption {
          type = lib.types.str;
          default = "20%";
          description = "Size limit of the cache tmpfs (only used memory counts).";
        };
      };

      openFirewall = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Open the ports remote apps such as Kore use (web server, JSON-RPC, event server).";
      };
    };

    config = lib.mkIf cfg.enable {
      # Mesa's GPU drivers (EGL/GBM, /run/opengl-driver). Desktop setups get
      # this implicitly; without it Kodi cannot open the display at all.
      hardware.graphics.enable = true;

      users.users.${cfg.user} = {
        isNormalUser = true;
        inherit (cfg) uid;
        description = "Kodi kiosk";
        # KMS/DRM output, GPU rendering, keyboards and remotes
        extraGroups = ["video" "render" "input"];
        # Start the user's systemd instance (PipeWire) at boot, before Kodi
        linger = true;
      };

      # HDMI-CEC, so the TV remote can drive Kodi as well
      services.udev.extraRules = ''
        SUBSYSTEM=="cec", GROUP="video", MODE="0660"
      '';

      fileSystems.${volatileDir} = lib.mkIf cfg.volatileCache.enable {
        device = "none";
        fsType = "tmpfs";
        options = [
          "size=${cfg.volatileCache.size}"
          "mode=0700"
          "uid=${toString cfg.uid}"
          "gid=${toString config.users.groups.${user.group}.gid}"
          "noatime"
        ];
      };

      # A PAM session gives Kodi a logind seat (needed for power off/reboot
      # and for WirePlumber's Bluetooth support) and an XDG runtime directory.
      # Same approach as nixpkgs' services.cage.
      security.pam.services.kodi-kiosk.startSession = true;
      security.polkit.enable = true;

      systemd.defaultUnit = "graphical.target";

      systemd.services.kodi = {
        description = "Kodi media center";
        after = [
          "systemd-user-sessions.service"
          "systemd-logind.service"
          "getty@tty1.service"
          "user@${toString cfg.uid}.service"
          "network-online.target"
        ];
        wants = [
          "dbus.socket"
          "systemd-logind.service"
          "user@${toString cfg.uid}.service"
          "network-online.target"
        ];
        # Kodi takes over the first virtual terminal
        conflicts = ["getty@tty1.service"];
        before = ["graphical.target"];
        wantedBy = ["graphical.target"];
        unitConfig.ConditionPathExists = "/dev/tty1";

        serviceConfig = {
          User = cfg.user;
          PAMName = "kodi-kiosk";
          WorkingDirectory = user.home;

          ExecStartPre = lib.concatStringsSep " " ([
              "${declareTool} seed"
              "--kodi-home ${user.home}/.kodi"
              "--spec ${spec}"
            ]
            ++ lib.optional cfg.volatileCache.enable "--volatile-dir ${volatileDir}");
          # kodi-standalone restarts Kodi after a crash and exits cleanly when
          # Kodi is quit; systemd then starts it again
          ExecStart = "${cfg.package}/bin/kodi-standalone ${lib.escapeShellArgs cfg.extraArgs}";
          Restart = "always";
          RestartSec = 2;

          # Run on the virtual terminal, and show up in `who` like a login
          TTYPath = "/dev/tty1";
          TTYReset = true;
          TTYVHangup = true;
          TTYVTDisallocate = true;
          StandardInput = "tty-fail";
          StandardOutput = "journal";
          StandardError = "journal";
          UtmpIdentifier = "%n";
          UtmpMode = "user";
          IgnoreSIGPIPE = false;
        };
      };

      # Second pass once Kodi is running: enable add-ons and apply settings
      # that depend on them. Restarted together with Kodi.
      systemd.services.kodi-declare = {
        description = "Apply declared Kodi add-ons and settings";
        after = ["kodi.service"];
        bindsTo = ["kodi.service"];
        wantedBy = ["kodi.service"];
        # Keep retrying while Kodi runs (e.g. a slow first start); BindsTo
        # stops the retries when Kodi stops
        unitConfig.StartLimitIntervalSec = 0;
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          User = cfg.user;
          ExecStart = "${declareTool} apply --spec ${spec}";
          Restart = "on-failure";
          RestartSec = 30;
        };
      };

      networking.firewall = lib.mkIf cfg.openFirewall {
        # Web server (Kore, web interface) and JSON-RPC over TCP
        allowedTCPPorts = [webserverPort 9090];
        # Event server (some remote apps)
        allowedUDPPorts = [9777];
      };
    };
  };
}
