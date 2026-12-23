# Home Manager module for wallpaperpicker: the package, a login autostart,
# a Plasma shortcut, and colors from the wallpaper (matugen for the picker's
# own UI; for Plasma, either matugen's whole color scheme or Plasma's own
# accent color). My dotfiles use it too (modules/desktop/wallpaper-picker.nix).
# Exposed as homeModules.wallpaperpicker; see the README and ./home-template
# for a ready-made flake for other distros.
#
# The shortcut and plasmaColors need plasma-manager's module imported too.
# Everything else works on any desktop the picker runs on.
{ self }:
{ config, lib, pkgs, options, ... }:
let
  cfg = config.programs.wallpaperpicker;
  system = pkgs.stdenv.hostPlatform.system;

  # This flake's build. matugen's template and scheme come from it even when
  # `package` is some other build.
  picker = self.packages.${system}.wallpaperpicker;
  matugenScheme = picker.matugenScheme;

  hasPlasmaManager = options ? programs.plasma.hotkeys;
  usesPlasma = cfg.hotkey != null || cfg.themesHotkey != null || cfg.plasmaColors != null;

  # What's installed and run: the package, through nixGL if asked.
  installed = if cfg.nixGL then config.lib.nixGL.wrap cfg.package else cfg.package;
  exe = "${installed}/bin/wallpaperpicker";

  schemeDir = "${config.xdg.dataHome}/color-schemes";
  kwriteconfig = "${pkgs.kdePackages.kconfig}/bin/kwriteconfig6";
  kreadconfig = "${pkgs.kdePackages.kconfig}/bin/kreadconfig6";
  applyColorScheme = "${pkgs.kdePackages.plasma-workspace}/bin/plasma-apply-colorscheme";

  # A matugen color role as KDE writes colors ("r,g,b").
  c = role: "{{colors.${role}.default.red}},{{colors.${role}.default.green}},{{colors.${role}.default.blue}}";

  # One [Colors:*] group. The negative/neutral/positive colors are Breeze
  # Dark's, so errors and warnings still look like errors and warnings.
  colorGroup = name: bg: alt: ''
    [Colors:${name}]
    BackgroundNormal=${c bg}
    BackgroundAlternate=${c alt}
    DecorationFocus=${c "primary"}
    DecorationHover=${c "primary"}
    ForegroundNormal=${c "on_surface"}
    ForegroundInactive=${c "on_surface_variant"}
    ForegroundActive=${c "primary"}
    ForegroundLink=${c "primary"}
    ForegroundVisited=${c "tertiary"}
    ForegroundNegative=218,68,83
    ForegroundNeutral=246,116,0
    ForegroundPositive=39,174,96
  '';

  # A Plasma color scheme in matugen's template syntax, laid out like
  # Breeze Dark (ColorEffects copied from it). Always dark.
  kdeTemplate = pkgs.writeText "matugen-kde.colors" ''
    [ColorEffects:Disabled]
    Color=56,56,56
    ColorAmount=0
    ColorEffect=0
    ContrastAmount=0.65
    ContrastEffect=1
    IntensityAmount=0.1
    IntensityEffect=2

    [ColorEffects:Inactive]
    ChangeSelectionColor=true
    Color=112,111,110
    ColorAmount=0.025
    ColorEffect=2
    ContrastAmount=0.1
    ContrastEffect=2
    Enable=false
    IntensityAmount=0
    IntensityEffect=0

    ${colorGroup "Window" "surface_container" "surface_container_high"}
    ${colorGroup "View" "surface" "surface_container_low"}
    ${colorGroup "Button" "surface_container_high" "surface_container_highest"}
    ${colorGroup "Header" "surface_container" "surface_container_low"}
    ${colorGroup "Header][Inactive" "surface_container_low" "surface_container"}
    ${colorGroup "Tooltip" "surface_container_highest" "surface_container_high"}
    ${colorGroup "Complementary" "surface_container_lowest" "surface_container"}
    [Colors:Selection]
    BackgroundNormal=${c "primary"}
    BackgroundAlternate=${c "primary_container"}
    DecorationFocus=${c "primary"}
    DecorationHover=${c "primary"}
    ForegroundNormal=${c "on_primary"}
    ForegroundInactive=${c "on_primary"}
    ForegroundActive=${c "on_primary"}
    ForegroundLink=${c "on_primary"}
    ForegroundVisited=${c "on_primary"}
    ForegroundNegative=176,55,69
    ForegroundNeutral=198,92,0
    ForegroundPositive=23,104,57

    [General]
    ColorScheme=Matugen
    Name=Matugen

    [KDE]
    contrast=4

    [WM]
    activeBackground=${c "surface_container"}
    activeBlend=${c "on_surface"}
    activeForeground=${c "on_surface"}
    inactiveBackground=${c "surface_container_low"}
    inactiveBlend=${c "on_surface_variant"}
    inactiveForeground=${c "on_surface_variant"}
  '';

  # plasma-apply-colorscheme does nothing when asked for the scheme that's
  # already in use, even if its file has changed, so take turns between
  # Matugen and a copy of it named MatugenAlt.
  applyMatugenScheme = pkgs.writeShellScript "apply-matugen-colorscheme" ''
    if [[ $(${kreadconfig} --file kdeglobals --group General --key ColorScheme) == Matugen ]]; then
      ${pkgs.gnused}/bin/sed -e 's/^ColorScheme=Matugen$/ColorScheme=MatugenAlt/' \
        -e 's/^Name=Matugen$/Name=Matugen (alt)/' \
        "${schemeDir}/Matugen.colors" > "${schemeDir}/MatugenAlt.colors"
      exec ${applyColorScheme} MatugenAlt
    fi
    exec ${applyColorScheme} Matugen
  '';
in
{
  options.programs.wallpaperpicker = {
    enable = lib.mkEnableOption "wallpaperpicker, a swatch-deck wallpaper picker for Quickshell";

    package = lib.mkOption {
      type = lib.types.package;
      default = picker;
      defaultText = lib.literalExpression "nix-packages.packages.\${system}.wallpaperpicker";
      description = "The picker to install.";
    };

    nixGL = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Run the picker through nixGL, with Home Manager's
        `targets.genericLinux.nixGL` (set that up too). Needed on distros
        other than NixOS, where programs from Nix can't find the graphics
        drivers otherwise and the picker never appears. Leave it off on NixOS.
      '';
    };

    autostart = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Start the picker in the background on login (an XDG autostart entry).";
    };

    hotkey = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "Meta+Space";
      description = ''
        A Plasma shortcut that opens and closes the picker
        (`wallpaperpicker toggle`). Needs plasma-manager. On other desktops,
        bind `wallpaperpicker toggle` to a key in the desktop's own config.
      '';
    };

    themesHotkey = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "Meta+Alt+T";
      description = ''
        A Plasma shortcut that opens and closes the desktop theme chooser
        (`wallpaperpicker themes`), without the picker. Needs plasma-manager.
        On other desktops, bind `wallpaperpicker themes` in the desktop's
        own config.
      '';
    };

    loginScreen = {
      enable = lib.mkEnableOption ''
        the login screen copy for the SDDM theme (wallpaperpicker-sddm,
        set up on the NixOS side by nixosModules.wallpaperpicker-login).
        The greeter can't read your home, so the current wallpaper (a still
        frame for a video), the matugen colors, the desktop and lock theme
        choices, your avatar and the lock stats are copied to `dir` whenever
        they change. Nothing secret is copied; the folder is world-readable
      '';

      dir = lib.mkOption {
        type = lib.types.str;
        default = "/var/lib/wallpaperpicker-login";
        description = ''
          Where the copy goes. Must match the NixOS module's (its default is
          the same), which creates it writable by you.
        '';
      };
    };

    wallpaperDir = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "~/Pictures/Wallpaper";
      description = ''
        The folder the picker lists wallpapers from, as a starting value.
        It's written to the picker's settings.json only while no folder has
        been chosen there: the key is missing or empty, or still the
        picker's built-in default (`~/Pictures/wallpapers`). A folder picked
        in the picker's settings is never overwritten. `null` leaves
        settings.json alone.
      '';
    };

    matugen = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Color the picker's own UI from the wallpaper. The picker runs
          matugen on every wallpaper it sets; this writes the matugen config
          (~/.config/matugen/config.toml) that tells it where the picker's
          colors go. Replaces any matugen config you already have. Off, the
          picker goes back to its built-in colors.
        '';
      };
    };

    desktopTheme = {
      theme = lib.mkOption {
        type = lib.types.nullOr (lib.types.enum [
          "hud" "terminal" "cosmos" "zen" "xianxia" "cyberpunk" "wabisabi" "artdeco"
          "gothic" "newspaper" "wasteland" "observatory" "abyss" "siege" "sekiro"
          "pixelroom" "gloam" "vesper" "moonwake" "theorem" "briar"
        ]);
        default = null;
        example = "cyberpunk";
        description = ''
          A desktop theme from the rice the picker comes from, drawn over the
          wallpaper and still colored by it. It also picks the wallpaper
          transition (the theme's own, in place of the one chosen in the
          picker's settings) and gives the picker the theme's fonts and
          corners. Not drawn on Plasma, where Plasma draws the wallpaper.

          - `"hud"` (HUD): a dot grid and vignette, viewfinder brackets in
            the corners and a player readout.
          - `"terminal"` (Mainframe): scanlines, a tube vignette and a
            console frame.
          - `"cosmos"` (Astral): a starfield and nebula.
          - `"zen"` (Still): only a faint vignette.
          - `"xianxia"` (Cave Abode): ink bleeding in from the edges, mist and
            motes of qi.
          - `"cyberpunk"` (Neon Noir): a noir shade, neon spilling in from the
            sides, city haze, rain and a katakana neon sign.
          - `"wabisabi"` (Wabi-sabi): a washi veil with gold-mended cracks and
            the week's micro-season.
          - `"artdeco"` (Art Deco): a sunburst behind a skyline of towers.
          - `"gothic"` (Cathedral): shafts of stained-glass light and dust.
          - `"newspaper"` (Broadsheet): the wallpaper printed in halftone on
            newsprint.
          - `"wasteland"` (Wasteland): dust, rust and hazard tape.
          - `"observatory"` (Observatory): tonight's sky as an engraved star
            chart.
          - `"abyss"` (Abyss): the wallpaper sunk under the sea, as deep as
            the hour.
          - `"siege"` (Siege): a burning town's smoke, fires and embers.
          - `"sekiro"` (Sekiro): the season's sakura, fireflies, leaves or
            snow, and mist.
          - `"pixelroom"` (Pixel Room): a little pink room in pixel art,
            after chiezu's chiezus-rice (its sprites, shaders and sounds
            are chiezu's): the screen's edges dithered into plum with a few
            sparkles, and a nameplate for your room with a bunny peeking
            over it; a title-screen lock and an RPG dialog power menu, the
            desktop melting away in pixel columns. The one theme not
            colored by the wallpaper: it keeps its own plum and candy pink.
          - `"gloam"` (Gloam): a lamplit fern grotto, this package's own: deep
            blue edges, ferns and spores in the corners and seed-pod lamps
            hanging top right. It keeps its own dark and lamplight; the
            ferns take a little of the wallpaper.
          - `"vesper"` (Vesper): a candlelit room above a rainy city: wine-red
            velvet curtains either side and a candle bottom right.
          - `"moonwake"` (Moonwake): pines and low mist along the bottom, and
            tonight's moon in its real phase top right.
          - `"theorem"` (Theorem): compass arcs and ruled stars of violet and
            gold light in the corners.
          - `"briar"` (Briar): thorned vines in flower up both sides, and a
            wild rose top right that opens towards midnight.
          - `null`: no theme, the picker as it was.

          The levels and ranks some themes show come from the rice's lock
          screen, which isn't part of this, so they stay at the start.

          A rebuild changes the theme on screen within a few seconds.
          `wallpaperpicker theme next` (or `previous`, `toggle`, `off`, a
          name) switches it from a key binding, and so does DESKTOP THEME
          at the top of the picker's settings (a menu of them all) or T in
          the picker; that choice stands until this option changes, or until
          `wallpaperpicker theme reset` (or the settings' "Back to …").

          The desktop widgets (a clock with each theme's face, a music
          player, a system monitor, a dad joke) take the theme's look too;
          they're switched in the picker's settings, not here.
        '';
      };

      reserve = lib.genAttrs [ "top" "bottom" "left" "right" ] (edge: lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 0;
        example = 40;
        description = ''
          Pixels a bar (e.g. Noctalia's) takes along the ${edge} edge of the
          screen. The theme keeps its ornaments clear of it.
        '';
      });
    };

    plasmaColors = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum [ "matugen" "accent" ]);
      default = null;
      description = ''
        How Plasma follows the wallpaper. Needs plasma-manager.

        - `"matugen"`: a whole dark color scheme ("Matugen") made from each
          wallpaper: windows, buttons, headers, selection and title bars.
          Needs matugen.enable.
        - `"accent"`: Plasma's own accent color from wallpaper. Highlights,
          selection and focus follow the wallpaper; the rest stays your
          color scheme. Switching here from "matugen" re-applies
          `programs.plasma.workspace.colorScheme` at the next login, if set.
        - `null`: leaves Plasma's colors alone.
      '';
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      assertions = [
        {
          assertion = usesPlasma -> hasPlasmaManager;
          message = "programs.wallpaperpicker.hotkey, .themesHotkey and .plasmaColors need plasma-manager's Home Manager module imported.";
        }
        {
          assertion = cfg.plasmaColors == "matugen" -> cfg.matugen.enable;
          message = ''programs.wallpaperpicker.plasmaColors = "matugen" needs programs.wallpaperpicker.matugen.enable.'';
        }
      ];

      home.packages = [ installed ];

      xdg.configFile."autostart/wallpaperpicker.desktop" = lib.mkIf cfg.autostart {
        text = ''
          [Desktop Entry]
          Type=Application
          Name=wallpaperpicker
          Exec=${exe}
          Icon=preferences-desktop-wallpaper
        '';
      };

      xdg.configFile."matugen/config.toml" = lib.mkIf cfg.matugen.enable {
        text = ''
          [config]

          [templates.wallpaperpicker]
          input_path = "${picker}/share/wallpaperpicker/extras/matugen/quickshell.json.hbs"
          output_path = "${config.xdg.configHome}/wallpaperpicker/colors/Colors.json"
        '' + lib.optionalString (cfg.plasmaColors == "matugen") ''

          [templates.plasma]
          input_path = "${kdeTemplate}"
          output_path = "${schemeDir}/Matugen.colors"
          post_hook = "${applyMatugenScheme}"
        '';
      };

      # Read by the picker's services/DesktopTheme.qml, again every few
      # seconds, so a rebuild changes the theme without a restart.
      xdg.configFile."wallpaperpicker/desktoptheme-nix.json" = lib.mkIf (cfg.desktopTheme.theme != null) {
        text = builtins.toJSON {
          inherit (cfg.desktopTheme) theme;
          reserveTop = cfg.desktopTheme.reserve.top;
          reserveBottom = cfg.desktopTheme.reserve.bottom;
          reserveLeft = cfg.desktopTheme.reserve.left;
          reserveRight = cfg.desktopTheme.reserve.right;
        };
      };

      # Login screen copy (loginScreen): run at login, and again whenever a
      # watched file changes. The path unit watches the names, so files
      # replaced by a rename (the wallpaper link, Home Manager's links)
      # count too.
      systemd.user.services.wallpaperpicker-login-sync = lib.mkIf cfg.loginScreen.enable {
        Unit.Description = "Copy the wallpaper picker's look for the login screen";
        Service = {
          Type = "oneshot";
          ExecStart = toString (pkgs.writeShellScript "wallpaperpicker-login-sync" ''
            set -u
            umask 022
            dir=${lib.escapeShellArg cfg.loginScreen.dir}
            if [ ! -w "$dir" ]; then
              echo "$dir is missing or not writable; is the NixOS module on?" >&2
              exit 0
            fi
            dst="$dir/home"
            # $1: source, $2: path under the copy's home. A source that's
            # gone is removed from the copy too.
            copy() {
              if [ -e "$1" ]; then
                mkdir -p "$(dirname "$dst/$2")"
                cp -L --no-preserve=mode,ownership "$1" "$dst/$2.tmp" \
                  && mv -f "$dst/$2.tmp" "$dst/$2"
              else
                rm -f "$dst/$2"
              fi
            }
            copy "$HOME/.cache/current_wallpaper" .cache/current_wallpaper
            copy "$HOME/.cache/current_avatar" .cache/current_avatar
            copy "$HOME/.cache/quickshell/lockstats.json" .cache/quickshell/lockstats.json
            state="${config.xdg.configHome}/wallpaperpicker"
            for f in colors/Colors.json desktoptheme.json desktoptheme-nix.json lockscreen.json; do
              copy "$state/$f" ".config/wallpaperpicker/$f"
            done
          '');
        };
        Install.WantedBy = [ "default.target" ];
      };

      systemd.user.paths.wallpaperpicker-login-sync = lib.mkIf cfg.loginScreen.enable {
        Unit.Description = "Watch the wallpaper picker's look for the login screen";
        Path.PathChanged =
          map (f: "${config.home.homeDirectory}/.cache/${f}") [
            "current_wallpaper"
            "current_avatar"
            "quickshell/lockstats.json"
          ]
          ++ map (f: "${config.xdg.configHome}/wallpaperpicker/${f}") [
            "colors/Colors.json"
            "desktoptheme.json"
            "desktoptheme-nix.json"
            "lockscreen.json"
          ];
        Install.WantedBy = [ "default.target" ];
      };

      # Starting wallpaper folder. settings.json is the picker's own, edited
      # from its settings screen, so only an unchosen folder is filled in.
      # The picker watches the file and picks up the change while running.
      home.activation.wallpaperpickerFolder = lib.mkIf (cfg.wallpaperDir != null)
        (lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          wpState="${config.xdg.configHome}/wallpaperpicker"
          wpSettings="$wpState/settings.json"
          wpDir=${lib.escapeShellArg cfg.wallpaperDir}
          wpJq=${pkgs.jq}/bin/jq
          # $1: the settings to start from ("{}" for none).
          wpWrite() {
            if [ -n "''${DRY_RUN:-}" ]; then
              echo "Would set wallpaperDir to $wpDir in $wpSettings"
              return
            fi
            mkdir -p "$wpState"
            printf '%s' "$1" | "$wpJq" --arg d "$wpDir" '.wallpaperDir = $d' > "$wpSettings.tmp" \
              && mv "$wpSettings.tmp" "$wpSettings"
          }
          if [ ! -e "$wpSettings" ]; then
            # An old kwepaperpicker folder is moved here by the picker on its
            # first start, settings and all; leave the folder choice to it.
            if [ ! -e "${config.xdg.configHome}/kwepaperpicker/settings.json" ]; then
              wpWrite '{}'
            fi
          elif wpCurrent=$("$wpJq" -r '.wallpaperDir // ""' "$wpSettings"); then
            case "$wpCurrent" in
              ""|"~/Pictures/wallpapers"|"~/Pictures/wallpapers/")
                verboseEcho "Setting the wallpaper picker's folder to $wpDir"
                wpWrite "$(cat "$wpSettings")"
                ;;
            esac
          else
            warnEcho "$wpSettings isn't valid JSON; not setting the wallpaper folder."
          fi
        '');

      # Colors matugen wrote while matugen.enable was on would otherwise stay.
      home.activation.wallpaperpickerColors = lib.mkIf (!cfg.matugen.enable)
        (lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run rm -f "${config.xdg.configHome}/wallpaperpicker/colors/Colors.json"
        '');
    }

    # Only defined with plasma-manager imported, so the module also loads
    # without it (the assertion above explains if it's needed).
    (lib.optionalAttrs hasPlasmaManager (lib.mkMerge [
      (lib.mkIf usesPlasma { programs.plasma.enable = lib.mkDefault true; })

      (lib.mkIf (cfg.hotkey != null) {
        programs.plasma.hotkeys.commands."wallpaperpicker" = {
          name = "Wallpaper picker";
          key = cfg.hotkey;
          command = "${exe} toggle";
        };
      })

      (lib.mkIf (cfg.themesHotkey != null) {
        programs.plasma.hotkeys.commands."wallpaperpicker-themes" = {
          name = "Desktop theme chooser";
          key = cfg.themesHotkey;
          command = "${exe} themes";
        };
      })

      (lib.mkIf (cfg.plasmaColors == "accent") {
        programs.plasma.configFile."kdeglobals".General.accentColorFromWallpaper = true;

        # Back from the Matugen scheme, if that was in use. Runs once at the
        # first login after a switch that changes it.
        programs.plasma.startup.startupScript."wallpaperpicker-colors" =
          lib.mkIf (config.programs.plasma.workspace.colorScheme != null) {
            priority = 2;
            text = ''
              if [[ $(${kreadconfig} --file kdeglobals --group General --key ColorScheme) == Matugen* ]]; then
                ${applyColorScheme} ${config.programs.plasma.workspace.colorScheme}
              fi
            '';
          };
      })

      (lib.mkIf (cfg.plasmaColors == "matugen") {
        programs.plasma.configFile."kdeglobals".General.accentColorFromWallpaper = false;

        # Runs once at the first login after a switch that changes it, after
        # plasma-manager's own theme script.
        programs.plasma.startup.startupScript."wallpaperpicker-colors" = {
          priority = 2;
          text = ''
            # A leftover wallpaper accent would tint the scheme's own highlight.
            ${kwriteconfig} --file kdeglobals --group General --key AccentColor --delete
            # The current wallpaper's scheme now, rather than at the next one picked.
            if [ -e "$HOME/.cache/current_wallpaper" ]; then
              ${pkgs.matugen}/bin/matugen image "$HOME/.cache/current_wallpaper" --type ${matugenScheme} --source-color-index 0
            fi
          '';
        };
      })
    ]))
  ]);
}
