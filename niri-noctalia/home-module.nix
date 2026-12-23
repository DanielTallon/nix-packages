# My Niri + Noctalia desktop for other distros (PikaOS, Debian, ...), through
# Home Manager: homeModules.niri-noctalia. The setup command (cli.sh) puts it in
# place; see the README.
#
# How it looks is in rice/, copied from my dotfiles (github:DanielTallon/nixed)
# by a script there. Don't edit those files here: the next copy would undo it.
# What only fits my machines is left out below: monitors, NixOS paths,
# cyber-sounds.
#
# Other desktops on the machine are left alone: every service is tied to
# niri.service, and no Plasma settings are written.
{ self }:
{ config, lib, pkgs, ... }:
let
  cfg = config.niriNoctalia;
  mkCli = import ./cli.nix;
  system = pkgs.stdenv.hostPlatform.system;
  nixPackages = self.packages.${system};
  inherit (config.home) homeDirectory profileDirectory;

  # niri from Nix, or the distro's when package = null.
  niriBin = if cfg.niriPackage == null then "/usr/bin" else "${cfg.niriPackage}/bin";
  niriInputs = lib.optional (cfg.niriPackage != null) cfg.niriPackage;

  widthTools = import ./width-tools.nix { inherit pkgs; niri = "${niriBin}/niri"; };

  # --- Lock screen passwords ---
  # Both lock screens ask PAM for the "login" service. Nix's PAM can't read
  # Debian's /etc/pam.d/login (its @include lines are a Debian addition), so
  # every password would be refused. They get this small service instead,
  # which checks the password with pam_unix. The system script gives
  # pam_unix the distro's setuid helper (unix_chkpwd) where it looks for it.
  pamDir = pkgs.writeTextDir "niri-noctalia" ''
    auth     required pam_unix.so nullok
    account  required pam_unix.so
    password required pam_deny.so
    session  required pam_deny.so
  '';
  # Noctalia's service name is fixed, so its helper gets a preload that
  # swaps it.
  pamShim = pkgs.runCommandCC "niri-noctalia-pam-shim" { buildInputs = [ pkgs.linux-pam ]; } ''
    mkdir -p $out/lib
    $CC -shared -fPIC -Wall -Werror -DCONFDIR='"${pamDir}"' \
      ${./pam-shim.c} -o $out/lib/pam-shim.so -lpam
  '';
  pamHelper = pkgs.writeShellScript "noctalia-pam-helper" ''
    export LD_PRELOAD=${pamShim}/lib/pam-shim.so
    exec ${pkgs.noctalia}/libexec/noctalia/noctalia-pam-helper "$@"
  '';
  # The same check from a terminal: `niri-noctalia check-lock`.
  checkLock = pkgs.writeShellScript "niri-noctalia-check-lock" ''
    export LD_PRELOAD=${pamShim}/lib/pam-shim.so
    exec ${lib.getExe pkgs.pamtester} niri-noctalia "$(${pkgs.coreutils}/bin/id -un)" authenticate acct_mgmt
  '';
  # The picker's themed locks take the service from their QML.
  picker = nixPackages.wallpaperpicker.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      substituteInPlace $out/share/wallpaperpicker/modules/lock/LockContext.qml \
        --replace-fail 'pamConfig: "login"' 'pamConfig: "niri-noctalia"' \
        --replace-fail 'pamConfigDirectory: "/etc/pam.d"' 'pamConfigDirectory: "${pamDir}"'
    '';
  });

  # --- rice/config.kdl, minus my machine ---
  # Drops the output blocks (with the comments right above them) and the
  # cyber-sounds binds, points Mod+B at cfg.browser, and ends with
  # local.kdl, which is the user's to edit and wins over everything here.
  localKdl = "${config.xdg.configHome}/niri/local.kdl";
  kdlString = s: ''"${lib.escape [ "\\" "\"" ] s}"'';
  browserBind = "    Mod+B hotkey-overlay-title=\"Browser\" { spawn ${lib.concatMapStringsSep " " kdlString cfg.browser}; }";
  niriConfig = pkgs.runCommand "niri-config.kdl" {
    nativeBuildInputs = [ (if cfg.niriPackage == null then pkgs.niri else cfg.niriPackage) ];
    inherit browserBind;
  } ''
    {
      echo "// Written by Home Manager from github:DanielTallon/nix-packages. Don't edit it here:"
      echo "// put monitors, keybinds and other changes in ${localKdl}."
      tail -n +6 ${./rice/config.kdl} | awk '
        /^output "/ { skip = 1; held = "" }
        skip { if (/^}/) skip = 0; next }
        /^\/\// { held = held $0 "\n"; next }
        /"cyber-sounds"/ || /cyber-sounds\.nix/ || /^ *\/\/ (Numpad 5: KP_5|Typing beep pitch)/ { next }
        /^ *Mod\+B / { print ENVIRON["browserBind"]; found = 1; next }
        { printf "%s", held; held = ""; print }
        END { printf "%s", held; exit !found }
      '
      echo
      echo "// Yours to edit. Settings and keybinds there win over the ones above."
      echo 'include optional=true "${localKdl}"'
    } > $out
    if grep -nE '^output|cyber-sounds"|brave-origin' $out; then
      echo "rice/config.kdl changed shape: the lines above should have been dropped" >&2
      exit 1
    fi
    niri validate --config $out
  '';

  # --- Noctalia: rice/layout.nix and rice/settings.toml, minus my machine ---
  # These are its defaults. Changes made in its settings window are saved to
  # ~/.local/state/noctalia/settings.toml and win.
  # (fromTOML won't take a store path, so Vinyl's goes in afterwards.)
  layoutToml = fromTOML (import ./rice/layout.nix { vinyl = "@vinyl@"; });
  layout = layoutToml // {
    plugins = layoutToml.plugins // {
      source = map
        (s: s // { location = lib.replaceStrings [ "@vinyl@" ] [ "${nixPackages.noctalia-vinyl}" ] s.location; })
        layoutToml.plugins.source;
    };
  };
  mine = fromTOML (builtins.readFile ./rice/settings.toml);
  # The audio visualizer along the bottom of my screen, moved to theirs.
  visualizerId = "desktop-widget-0000000000000002";
  visualizerWidget = mine.desktop_widgets.widget.${visualizerId} // {
    inherit (cfg.visualizer) output;
    placement_width = cfg.visualizer.width * 1.0;
    placement_height = cfg.visualizer.height * 1.0;
    cx = cfg.visualizer.width / 2.0;
    cy = cfg.visualizer.height - 3.0;
    box_width = cfg.visualizer.width - 48.0;
  };
  noctaliaSettings =
    lib.recursiveUpdate
      (removeAttrs layout [ "desktop_widgets" ])
      (removeAttrs mine [ "config_version" "desktop_widgets" "location" "lockscreen_widgets" ] // {
        lockscreen = removeAttrs mine.lockscreen [ "wallpaper" ];
        # Everything its welcome screen asks is set here.
        shell = mine.shell // { setup_wizard_enabled = false; };
        # The picker draws the wallpaper.
        wallpaper = { enabled = false; };
        widget = mine.widget // {
          launcher = removeAttrs mine.widget.launcher [ "custom_image" ];
        };
      })
    // lib.optionalAttrs (cfg.visualizer != null) {
      desktop_widgets = mine.desktop_widgets // {
        enabled = true;
        widget_order = [ visualizerId ];
        widget.${visualizerId} = visualizerWidget;
      };
    };

  # --- The login screen entry runs this ---
  # -l tells niri-session it's already in a login shell. Without it, it
  # starts one, and Debian's /etc/profile would reset the PATH set here.
  # What's exported reaches every app and service in the session.
  session = pkgs.writeShellScriptBin "niri-noctalia-session" ''
    . "${profileDirectory}/etc/profile.d/hm-session-vars.sh"
    case ":$PATH:" in
      *":${profileDirectory}/bin:"*) ;;
      *) export PATH="${profileDirectory}/bin:$PATH" ;;
    esac
    # Qt apps use the colors and icons set in Plasma.
    export QT_QPA_PLATFORMTHEME=kde XDG_MENU_PREFIX=plasma-
    exec ${niriBin}/niri-session -l
  '';

  # Plasma's password prompt from the distro. Nix's can't work here: polkit
  # only accepts its own setuid helper.
  polkitAgent = pkgs.writeShellScript "niri-polkit-agent" ''
    for f in /usr/lib/*/libexec/polkit-kde-authentication-agent-1 \
             /usr/libexec/polkit-kde-authentication-agent-1 \
             /usr/lib/polkit-kde-authentication-agent-1; do
      [ -x "$f" ] && exec "$f"
    done
    echo "No polkit-kde-agent found; install the distro's package for it." >&2
    exit 1
  '';

  systemScript = pkgs.replaceVarsWith {
    src = ./system.sh;
    isExecutable = true;
    replacements = {
      gpuSetup = lib.getExe config.targets.genericLinux.gpu.setupPackage;
      session = "${profileDirectory}/bin/niri-noctalia-session";
      nvidia = if config.targets.genericLinux.gpu.nvidia.enable then "1" else "";
    };
  };

  # PikaOS's wallpapers, as a starter set.
  pikaWallpapers = pkgs.fetchFromGitHub {
    owner = "PikaOS-Linux";
    repo = "pkg-pika-wallpapers";
    rev = "3ce68511b5f7146f7ac1795f7858ce8f0749debb";
    hash = "sha256-n2yzcljbBdDr0eYoU4Aborxdgy/dGYR8Uo3ok1E/0Qg=";
  };

  niriService = description: exec: {
    Unit = {
      Description = description;
      After = [ "niri.service" ];
      PartOf = [ "niri.service" ];
    };
    Service = {
      ExecStart = exec;
      Restart = "on-failure";
    };
    Install.WantedBy = [ "niri.service" ];
  };
in
{
  imports = [
    ./rice/ghostty
    self.homeModules.wallpaperpicker
  ];

  options.niriNoctalia = {
    enable = lib.mkEnableOption "the Niri + Noctalia desktop";

    niriPackage = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = import ./niri.nix { inherit pkgs; };
      defaultText = lib.literalMD "niri with the patches in niri.nix";
      description = ''
        The niri to run. `null` uses the distro's own (/usr/bin/niri), which
        must be 26.04 or newer.
      '';
    };

    browser = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.str;
      default = [ "xdg-open" "https://duckduckgo.com" ];
      example = [ "flatpak" "run" "com.brave.Browser" ];
      description = "The command Mod+B runs.";
    };

    visualizer = lib.mkOption {
      default = null;
      description = ''
        The audio visualizer along the bottom of one monitor. Width and
        height are the monitor's size divided by its scale.
      '';
      type = lib.types.nullOr (lib.types.submodule {
        options = {
          output = lib.mkOption { type = lib.types.str; example = "DP-1"; };
          width = lib.mkOption { type = lib.types.ints.positive; example = 2560; };
          height = lib.mkOption { type = lib.types.ints.positive; example = 1440; };
        };
      });
    };
  };

  config = lib.mkIf cfg.enable {
    home.stateVersion = lib.mkDefault "26.11";
    # Leave `man` to the distro; Nix's would come first in PATH.
    programs.man.enable = false;
    manual.manpages.enable = false;

    home.packages = niriInputs ++ [
      session
      (mkCli { inherit pkgs checkLock; system = systemScript; })
      widthTools.centerExpand
      pkgs.xwayland-satellite
      pkgs.btop
      pkgs.nerd-fonts.jetbrains-mono
    ]
    ++ lib.attrValues (import ./tools.nix { inherit pkgs; niri = niriInputs; });
    fonts.fontconfig.enable = true;

    # --- Niri ---
    systemd.user.packages = niriInputs; # niri.service
    xdg.configFile."niri/config.kdl".source = niriConfig;
    home.activation.niriLocalConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ ! -e "${localKdl}" ]; then
        run mkdir -p "$(dirname "${localKdl}")"
        run cp --no-preserve=mode,ownership ${./local.kdl} "${localKdl}"
      fi
    '';
    # GNOME's portal shares the screen, KDE's opens files.
    # Only read in Niri sessions. The system script installs the first.
    xdg.configFile."xdg-desktop-portal/niri-portals.conf".text = ''
      [preferred]
      default=gnome;gtk
      org.freedesktop.impl.portal.Access=gtk
      org.freedesktop.impl.portal.Notification=gtk
      org.freedesktop.impl.portal.FileChooser=kde;gtk
      org.freedesktop.impl.portal.Secret=kwallet
    '';

    systemd.user.services = {
      niri-lone-window-wide = niriService "Widen a window that is alone on its Niri workspace"
        (lib.getExe widthTools.loneWindowWide);
      niri-center-expand = niriService "Put back the width of a column widened by Meta+C in Niri"
        "${lib.getExe widthTools.centerExpand} watch";
      niri-polkit-agent = niriService "KDE polkit authentication agent for Niri" "${polkitAgent}";
      # A service rather than the module's autostart entry, which would
      # start the picker in the machine's other desktops too.
      niri-wallpaperpicker = niriService "Wallpaper picker (draws the wallpaper in Niri)"
        "${lib.getExe config.programs.wallpaperpicker.package} start";
      # Home Manager's unit starts with any desktop; keep it to Niri.
      noctalia = {
        Unit.After = lib.mkForce [ "niri.service" ];
        Unit.PartOf = lib.mkForce [ "niri.service" ];
        Install.WantedBy = lib.mkForce [ "niri.service" ];
        Service.Environment = [ "NOCTALIA_PAM_HELPER_PATH=${pamHelper}" ];
      };
    };

    # --- Noctalia ---
    programs.noctalia = {
      enable = true;
      systemd.enable = true;
      settings = noctaliaSettings;
    };

    # --- Wallpaper picker ---
    programs.wallpaperpicker = {
      enable = true;
      package = picker;
      autostart = false;
      wallpaperDir = "~/Pictures/Wallpaper";
      matugen.enable = true; # its own colors only; Plasma's stay as they are
    };
    # Something to pick from on the first login. Only if there's no such
    # folder yet.
    home.activation.seedWallpapers = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ ! -e "${homeDirectory}/Pictures/Wallpaper" ]; then
        run mkdir -p "${homeDirectory}/Pictures/Wallpaper"
        run cp --no-preserve=mode,ownership \
          ${pikaWallpapers}/backgrounds/pika/* \
          "${homeDirectory}/Pictures/Wallpaper/"
      fi
    '';
  };
}
