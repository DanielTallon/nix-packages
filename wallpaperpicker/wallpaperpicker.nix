{ lib, stdenvNoCC, fetchFromGitLab, fetchFromGitHub, makeWrapper, writeText, quickshell, qt6, matugen, ffmpeg, curl, python3, coreutils, glib, libnotify, grim, cava, util-linux, pipewire, material-symbols, maple-mono, google-fonts, nerd-fonts, noto-fonts, noto-fonts-cjk-serif, adwaita-fonts, ...}:

# Upstream is qs-kwepaperpicker, a Quickshell config folder meant to live
# (writable) in ~/.config/kwepaperpicker. Here it is renamed wallpaperpicker,
# lives read-only in the store and is run with `qs -p`; the two files it
# writes at runtime (its settings and the matugen colour scheme) are moved to
# ~/.config/wallpaperpicker instead. An existing ~/.config/kwepaperpicker
# (from upstream's install.sh or an older build of this package) is moved
# there on first run, so existing settings carry over.
let
  # The rice the picker was cut from (dhrruvsharma/shell, GPL-3.0-or-later).
  # Its desktop themes are brought back from here: see prePatch.
  rice = fetchFromGitHub {
    owner = "dhrruvsharma";
    repo = "shell";
    rev = "7bb5097e0e67fb57022ee64e986db0203e2cc9b3";
    hash = "sha256-SQzH0JnWUhzL9qiiYje/lW2Mucvl3jONSEe4ALh2lYw=";
  };

  # What the desktop themes' layers need from the rice, beyond what the
  # picker already has: their layers, the ornaments they're drawn with (many
  # shared with the rice's lock screens), the services they read, and their
  # shaders (prebuilt .qsb, as the rice ships them).
  riceFiles = [
    "modules/desktoptheme"
    "components/CuspFrame.qml" "components/DecoFrame.qml"
    "components/HazardStripes.qml" "components/PanelDecor.qml"
    "components/PingArcs.qml"
    "components/Rivet.qml" "components/ScaleTicks.qml"
    "components/ThemeShapes.qml"
    "modules/lock/themes/abyss/Deep.qml" "modules/lock/themes/abyss/ZoneGauge.qml"
    "modules/lock/themes/arcade/HudCorners.qml"
    "modules/lock/themes/artdeco/Deco.qml" "modules/lock/themes/artdeco/DecoDial.qml"
    "modules/lock/themes/cyberpunk/Neon.qml"
    "modules/lock/themes/gothic/Gothic.qml"
    "modules/lock/themes/newspaper/Newsprint.qml" "modules/lock/themes/newspaper/NewsprintInk.qml"
    "modules/lock/themes/newspaper/Press.qml"
    "modules/lock/themes/observatory/Astrolabe.qml" "modules/lock/themes/observatory/Orb.qml"
    "modules/lock/themes/observatory/Sky.qml" "modules/lock/themes/observatory/StarChart.qml"
    "modules/lock/themes/wabisabi/Wabi.qml"
    "modules/lock/themes/wasteland/ScrapPlate.qml" "modules/lock/themes/wasteland/Waste.qml"
    "modules/lock/themes/xianxia/Xian.qml"
    "services/DesktopTheme.qml" "services/LockStats.qml"
    "services/Battery.qml"
    # The desktop widgets (desktop-widgets.patch), and what they're drawn
    # with beyond the themes' own. Their lyrics and the miniature of them
    # all are left out (removed in prePatch).
    "modules/desktopwidgets"
    "components/DecoMask.qml" "components/HudFrame.qml"
    "components/HudMask.qml" "components/HudTick.qml" "components/NeonFrame.qml"
    "components/NeonMask.qml"
    "modules/lock/themes/abyss/DiveDial.qml" "modules/lock/themes/cyberpunk/NeonText.qml"
    "modules/lock/themes/gothic/RoseWindow.qml"
    "modules/lock/themes/wabisabi/Enso.qml"
    "services/DesktopWidgets.qml" "services/Media.qml" "services/System.qml"
    # The picker's other two looks (picker-looks.patch): the fan's blades and
    # dial, and the carousel's cards.
    "modules/wallpaper/FanHub.qml" "modules/wallpaper/FanWedge.qml"
    "modules/wallpaper/CarouselCard.qml"
    # The lock screens (lock-screen.patch, launcher-lock.bash): the lock and
    # its preview, every theme of it, and what they read.
    "Lock.qml" "LockPreview.qml" "modules/lock"
    "components/CavaShader.qml" "components/CuspMask.qml"
    "services/Cava.qml" "services/LockScreen.qml"
    # The power menu (power-menu.patch, `wallpaperpicker power`): a scene for
    # each desktop theme, drawn with the lock themes' pieces.
    "modules/power"
    # The workspace disc and the bar pet (pet-and-disc.patch): the disc and
    # its skins, the pet and its hub, and what they read (niri over its
    # socket, the installed apps for the hub, their icons).
    "modules/workspacedisc" "modules/pet"
    "services/WorkspaceDiscService.qml" "services/Pet.qml" "services/Niri.qml"
    "services/Anim.qml" "services/UIScale.qml" "services/AppRegistry.qml"
    "utils/FileUtils.qml" "scripts/app-icons.py"
    # The app launcher (launcher.patch, `wallpaperpicker launcher`): the
    # wheel and its faces, the trie and the card catalogue, and how they
    # dress for the desktop theme.
    "modules/launcher" "modules/control/ControlStyle.qml"
    "services/LauncherStyle.qml"
  ] ++ map (s: "shaders/${s}.frag.qsb") [
    "astrolabe" "desktop_abyss" "desktop_deco" "desktop_dust"
    "desktop_glass" "desktop_ink" "desktop_neon" "desktop_press"
    "desktop_stars" "desktop_washi"
    "lock_backdrop" "newsprint" "orb" "scrap_plate" "star_chart"
    "dive_dial" "enso" "rose"
    "fan_wedge"
    "abyss_hull" "abyss_view" "cava" "lock_crt"
    "lock_deco_door" "lock_dome" "lock_dustburst" "lock_flood"
    "lock_glitch" "lock_ink_backdrop" "lock_ink_dissolve" "lock_leaded"
    "lock_neon_city" "lock_sabi" "lock_shutter" "lock_space"
    "lock_transition" "lock_warp" "lock_washi"
    "lancet" "planet" "power_grade" "power_ink" "power_warp" "talisman"
  ];

  # The desktop themes' type: the Google Fonts the rice's installer fetches
  # (by file name, as google-fonts picks them), and the rest it installs.
  # Neon Noir's sign is set in Fragile Bombers, which isn't in nixpkgs (the
  # rice expects it installed already); without it the sign falls back to
  # the default font.
  themeFonts = google-fonts.override {
    fonts = [
      "Limelight" "PoiretOne" "JosefinSans" "UnifrakturMaguntia" "GrenzeGotisch"
      "Cinzel" "Alegreya" "PlayfairDisplay" "OldStandard" "Anton" "StardosStencil"
      "BigShouldersStencil" "BarlowCondensed" "BarlowSemiCondensed" "SpecialElite"
      "IMFeENrm28P" "IMFeENit28P" "IMFeENsc28P" "Almendra" "EBGaramond" "MarcellusSC"
      "Michroma" "B612" "B612Mono"
      "MaShanZheng" "YujiSyuku"
      "Orbitron" "Rubik"
    ];
  };

  # The system's fonts plus Material Symbols (the picker's icons) and the
  # desktop themes' type (Maple Mono for Pixel Room), so none of them need
  # be installed system-wide.
  fontsConf = writeText "wallpaperpicker-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <include ignore_missing="yes">/etc/fonts/fonts.conf</include>
      <dir>${material-symbols}/share/fonts</dir>
      <dir>${maple-mono.NF}/share/fonts</dir>
      <dir>${themeFonts}/share/fonts</dir>
      <dir>${nerd-fonts.jetbrains-mono}/share/fonts</dir>
      <dir>${nerd-fonts.iosevka}/share/fonts</dir>
      <dir>${noto-fonts}/share/fonts</dir>
      <dir>${noto-fonts-cjk-serif}/share/fonts</dir>
      <dir>${adwaita-fonts}/share/fonts</dir>
    </fontconfig>
  '';

  # matugen's scheme type: how bold the colors are. Every option is described
  # at the top of the dotfiles' modules/desktop/wallpaper-picker.nix.
  # home-module.nix reads this through passthru for its login re-apply, so
  # this is the only place to change it.
  matugenScheme = "scheme-vibrant";
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "wallpaperpicker";
  version = "0-unstable-2026-10-15";

  src = fetchFromGitLab {
    owner = "theblackdon";
    repo = "qs-kwepaperpicker";
    rev = "b95c0aa44ae3d83f94bd282fb3a3bee328cc932d";
    hash = "sha256-uqlMJOZTsKTXxbJQZRZEGWbk8vawHnkMucDl9qiicNg=";
  };

  # Delete (twice) or the trash button by the heart moves the local
  # wallpaper in front to the trash (gio trash), and unfavorites it. The one
  # on the desktop can't be: set another first.
  #
  # A chosen card used to grow into the wallpaper on the picker's screen,
  # which changed underneath it with no transition (only the other screens
  # got one). Now the preview fades to the desktop behind the card and the
  # wallpaper is set as the picker goes, so the transition plays everywhere.
  #
  # The full-screen preview of the card in front shows only while peeking
  # (Space), so the desktop stays behind the deck and the transition is the
  # first full look at a chosen wallpaper. A switch in the picker's settings
  # (wallpaperPreviewOnPeek) turns the always-on preview back on.
  #
  # Upstream ties its 16 wallpaper transitions to its rice's desktop themes,
  # which this package has none of, so only the circle ever played. A
  # TRANSITION chooser in the picker's settings (wallpaperTransition) picks
  # any of them, a random one each time, or (the default) the desktop
  # theme's own.
  #
  # Upstream always crops the wallpaper to fill the screen. A FILL MODE
  # chooser in the picker's settings (wallpaperFillMode) picks crop, fit,
  # stretch, center or tile, for the desktop and the full-screen preview.
  #
  # On Plasma, Plasma draws the wallpaper (plasma-apply-wallpaperimage), so
  # no transition ever played. Now the picker plays it in a see-through,
  # click-through window over Plasma's desktop, has Plasma change the
  # wallpaper under it as it starts, and steps aside once Plasma has. The
  # fill mode is passed to Plasma too (--fill-mode), so the two match.
  #
  # A Pixabay tab next to Wallhaven browses pixabay.com's free stock videos
  # (popular or latest, or a search) as live wallpapers, downloaded as MP4s
  # no wider than its 1080p / 4K chips allow. It needs a free Pixabay API
  # key (shown at pixabay.com/api/docs once signed in), entered in the
  # picker's settings like the Wallhaven one. Answers are kept for 24 hours,
  # as Pixabay asks. (Pexels was the first choice, but it has stopped
  # handing out new API keys.)
  #
  # The rice's desktop themes are back: a layer drawn over the wallpaper
  # (Neon Noir's rain and neon spill, HUD's dot grid and corner brackets,
  # Broadsheet printing the wallpaper in halftone…), the theme's own
  # wallpaper transition, and its fonts and corners in the picker. The
  # theme is read from desktoptheme-nix.json in the picker's state
  # folder, written by the Home Manager module's desktopTheme option, and
  # read again every few seconds, so a rebuild changes it without a
  # restart; with none set, nothing changes. `wallpaperpicker theme next`
  # (previous, toggle, reset, a name, off) switches it from a key binding,
  # with a notice naming the theme; that choice is kept in
  # desktoptheme.json until the Nix theme changes. Their files come from
  # the rice (riceFiles, copied in prePatch over the picker's stand-ins),
  # and desktop-themes.patch drops the registry's Hyprland hooks, adds the
  # two files, the IPC target and the launcher's `theme`, and swaps the
  # rice's bar layout for the room another program's bar takes
  # (desktopTheme.reserve).
  #
  # DESKTOP THEME at the top of the picker's settings picks one too: ‹ ›
  # step through them, the name opens a menu of them all, and a chip goes
  # back to the Nix one (theme-chooser.patch). In the picker, T is the next
  # theme and Shift+T the previous.
  #
  # The rice's desktop widgets too (desktop-widgets.patch): a clock with a
  # face for each desktop theme, a music player, a system monitor and a dad
  # joke, each in its own small surface over the wallpaper, in the theme's
  # look. All off to begin with; DESKTOP WIDGETS in the picker's settings
  # switches them, and each is dragged into place on the desktop. Which are
  # on and where they stand is kept in desktopwidgets.json in the state
  # folder. The lyrics widget (Spotify's, through a Go helper and a login
  # cookie) and the visualizer (Noctalia has one) stay out.
  prePatch = ''
    for f in ${lib.escapeShellArgs riceFiles}; do
      mkdir -p "$(dirname "$f")"
      cp -rT --no-preserve=mode "${rice}/quickshell/$f" "$f"
    done
    rm modules/desktopwidgets/LyricsWidget.qml modules/desktopwidgets/WidgetPreview.qml

    # Devaloka, one of the rice's themes, is left out: its files go here and
    # its hooks in gloam.patch.
    rm -r modules/lock/themes/devaloka
    rm modules/desktoptheme/DevalokaLayer.qml modules/desktopwidgets/DevalokaClock.qml \
      modules/power/DevalokaPower.qml

    # Siege and Sekiro are left out too: their hooks go in drop-themes.patch,
    # and what only they used isn't copied (riceFiles, themeFonts).
    rm -r modules/lock/themes/siege modules/lock/themes/sekiro
    rm modules/desktoptheme/S{iege,ekiro}Layer.qml modules/desktopwidgets/S{iege,ekiro}Clock.qml \
      modules/power/S{iege,ekiro}Power.qml

    # So are the launcher's wheel faces for those three.
    rm modules/launcher/{Konark,Shield,Tsuba}Face.qml

    # The launcher's own files (launcher/): wheel faces for this package's
    # own themes, and what starts the apps.
    cp -rT --no-preserve=mode ${./launcher/modules} modules
    install -m755 ${./launcher/scripts/launch-app} scripts/launch-app

    # Gloam's own files (gloam/).
    cp -rT --no-preserve=mode ${./gloam/modules} modules

    # Vesper's, Moonwake's, Theorem's and Briar's (nocturne/).
    cp -rT --no-preserve=mode ${./nocturne/modules} modules

    # Pixel Room's own files (pixel-room/), and chiezu's sounds.
    cp -rT --no-preserve=mode ${./pixel-room/modules} modules
    mkdir -p sounds/pixelroom
    cp --no-preserve=mode ${./pixel-room/sounds}/*.wav sounds/pixelroom/
  '';

  patches = [
    ./trash-wallpaper.patch
    ./wipe-on-picker-screen.patch
    ./preview-on-peek.patch
    ./choose-transition.patch
    ./fill-mode.patch
    ./plasma-transitions.patch
    ./pixabay-videos.patch
    ./desktop-themes.patch
    ./theme-chooser.patch
    ./desktop-widgets.patch
    ./self-update.patch
    ./picker-looks.patch
    ./lock-screen.patch
    # Every lock screen and widget clock on the 12-hour clock, with AM/PM.
    ./twelve-hour.patch
    # The power menu, hosted by the picker (and its scenes' clocks on the
    # 12-hour clock).
    ./power-menu.patch
    # The workspace disc and the bar pet, each off until switched on.
    ./pet-and-disc.patch
    # The desktop theme chooser in a window of its own (`wallpaperpicker
    # themes`): the themes down the left, the highlighted one's lock in
    # miniature over the wallpaper, what it is and what it changes.
    ./theme-window.patch
    # A seventeenth desktop theme, Pixel Room, after chiezu's pink pixel
    # rice (github.com/chiezuru/chiezus-rice): its registry entry, layer,
    # widget frame, meters and art, clock, Mochi the pixel capybara, its
    # "Title Screen" lock, an RPG dialog for its power menu, a Pixel disc
    # skin and a "pixels" wallpaper transition, and a calendar widget for
    # every theme. The new files are in pixel-room/.
    ./pixel-room.patch
    # Takes Devaloka out of the registries, and adds Gloam, a theme of this
    # package's own: a lamplit fern grotto (its layer, clock, widget frame,
    # "Lamplighter" lock, power menu, pet lamp and "lamplight" wallpaper
    # transition). The new files are in gloam/.
    ./gloam.patch
    # The desktop widgets on the largest screen, or the one chosen in the
    # picker's settings or with `wallpaperpicker widgets screen NAME` (the
    # rice puts them on whichever comes first).
    ./widget-screen.patch
    # Four more themes of this package's own, sharing one lock, power menu,
    # clock and layer (nocturne/): Vesper (a candlelit room above a rainy
    # city), Moonwake (pines under the real moon), Theorem (geometry in
    # light) and Briar (an overgrown garden by night), and their "curtain",
    # "moonrise", "proof" and "bloom" transitions.
    ./nocturne.patch
    # Takes Siege and Sekiro out of the registries, and the frames, meters
    # and ornaments only they wore.
    ./drop-themes.patch
    # "Match theme" in the TRANSITION chooser (the default): the desktop
    # theme's own transition. Any other choice wins over the theme.
    ./match-theme-transition.patch
    # The rice's app launcher in a window of its own (`wallpaperpicker
    # launcher`): a wheel of apps, a trie of their names, or a library card
    # catalogue (Ctrl+Tab switches), in the desktop theme's look, clear of
    # Noctalia's bar. The wheel gets faces for this package's own themes
    # (launcher/). Apps it and the pet's hub start get the session's
    # environment, not the picker's (scripts/launch-app).
    ./launcher.patch
  ];

  nativeBuildInputs = [ makeWrapper ];

  # Pixel Room's, Gloam's and the nocturnes' shaders, from their sources (the
  # rice's own ship prebuilt), and the wallpaper transitions again, which
  # pixel-room.patch, gloam.patch and nocturne.patch add to. The astrolabe
  # (Observatory's mark, and its wheel in the launcher) is the rice's with its
  # stars out of a constant array, which kept it from drawing on NVIDIA.
  buildPhase = ''
    runHook preBuild
    qsb=${lib.getExe' qt6.qtshadertools "qsb"}
    for f in ${./pixel-room/shaders}/*.frag ${./gloam/shaders}/*.frag ${./nocturne/shaders}/*.frag ${./launcher/shaders}/*.frag; do
      $qsb --qt6 -o "shaders/$(basename "$f").qsb" "$f"
    done
    $qsb --qt6 -o shaders/wallpaper_transition.frag.qsb shaders/wallpaper_transition.frag
    runHook postBuild
  '';

  postPatch = ''
    substituteInPlace settings/SettingsConfig.qml \
      --replace-fail 'Quickshell.shellPath("settings.json")' \
                     'Quickshell.env("WALLPAPERPICKER_STATE") + "/settings.json"'

    # On Plasma, default to letting Plasma set the wallpaper (as upstream does
    # for KineticWE) instead of drawing a second background over the desktop.
    # Only the default: a command saved in settings.json still wins.
    substituteInPlace settings/SettingsConfig.qml \
      --replace-fail 'readonly property string kineticweCommand: "noctalia-kwe msg wallpaper-set {}"' \
                     'readonly property string kineticweCommand: "noctalia-kwe msg wallpaper-set {}"
    readonly property bool plasma: (Quickshell.env("XDG_CURRENT_DESKTOP") ?? "").split(":").includes("KDE")
    readonly property string plasmaCommand: "plasma-apply-wallpaperimage {}"' \
      --replace-fail 'property string wallpaperCommand: root.kineticwe ? root.kineticweCommand : ""' \
                     'property string wallpaperCommand: root.kineticwe ? root.kineticweCommand : root.plasma ? root.plasmaCommand : ""'

    # settings.json is shared by every session, so a Plasma command saved
    # there would also run outside Plasma (e.g. under Niri), where it fails
    # and the wallpaper never changes. Outside Plasma, ignore it and draw
    # the wallpaper with Quickshell instead.
    substituteInPlace services/WallpaperEngine.qml \
      --replace-fail 'readonly property string command: SettingsConfig.wallpaperCommand.trim()' \
                     'readonly property string savedCommand: SettingsConfig.wallpaperCommand.trim()
    readonly property string command: !SettingsConfig.plasma && savedCommand.startsWith("plasma-apply-wallpaperimage") ? "" : savedCommand'

    # matugenScheme instead of matugen's default (tonal spot), which mutes the
    # wallpaper's colors. Both the scheme the desktop gets and the dry runs
    # the swatch cards are dressed in use it, so the cards still show what
    # each wallpaper will set. The palette cache's version names the scheme,
    # so changing it makes the picker read every wallpaper again.
    substituteInPlace scripts/wallpaper-apply \
      --replace-fail 'matugen image "$still" --source-color-index 0' \
                     'matugen image "$still" --type ${matugenScheme} --source-color-index 0'
    substituteInPlace scripts/wallpaper-palettes.py \
      --replace-fail '"--source-color-index", "0", "--dry-run"' \
                     '"--type", "${matugenScheme}", "--source-color-index", "0", "--dry-run"'
    substituteInPlace services/WallpaperSwatches.qml \
      --replace-fail 'JSON.stringify({ version: 1,' 'JSON.stringify({ version: "1-${matugenScheme}",' \
      --replace-fail 'd.version === 1' 'd.version === "1-${matugenScheme}"'

    substituteInPlace colors/Colors.qml \
      --replace-fail 'Quickshell.shellPath("colors/Colors.json")' \
                     'Quickshell.env("WALLPAPERPICKER_STATE") + "/colors/Colors.json"'

    # The launcher: its usage text and messages under the new name.
    substituteInPlace bin/kwepaperpicker \
      --replace-fail 'kwepaperpicker' 'wallpaperpicker'

    # Run the store copy, and make sure the state dir exists (moving the old
    # kwepaperpicker one over if that's all there is).
    # Quickshell finds a running instance by its config path, and the store
    # path changes with every update, so the picker is run through a symlink
    # that `start` points at this build: `toggle` from a newer build still
    # reaches the instance started by an older one.
    # `toggle` and `wallhaven` start the picker in the background first if it
    # isn't running (no autostart, `stop`ped, or killed), so a key binding
    # always works and never needs a terminal left open. If the one running
    # is an older build (the link points elsewhere, e.g. after a rebuild),
    # they stop it and start this one instead. `refresh` does only that; the
    # running picker calls it (self-update.patch) when it finds a newer build
    # installed, knowing its own by WALLPAPERPICKER_SELF.
    substituteInPlace bin/kwepaperpicker \
      --replace-fail 'cfg="''${XDG_CONFIG_HOME:-$HOME/.config}/wallpaperpicker"' \
                     'cfg="@out@/share/wallpaperpicker"
export WALLPAPERPICKER_SELF="$cfg"
export WALLPAPERPICKER_STATE="''${XDG_CONFIG_HOME:-$HOME/.config}/wallpaperpicker"
old="''${XDG_CONFIG_HOME:-$HOME/.config}/kwepaperpicker"
[[ -d $old && ! -e $WALLPAPERPICKER_STATE ]] && mv "$old" "$WALLPAPERPICKER_STATE"
mkdir -p "$WALLPAPERPICKER_STATE/colors"
# On NVIDIA, Qt decodes video wallpapers through nvidia-vaapi-driver, which
# can wait forever in vaSyncSurface when a render thread maps a frame: that
# thread never finishes and the whole picker freezes, usually at login. NVDEC
# (CUDA) decodes them without it. Other GPUs keep VA-API.
if [[ -e /proc/driver/nvidia/version ]]; then
    export QT_FFMPEG_DECODING_HW_DEVICE_TYPES="''${QT_FFMPEG_DECODING_HW_DEVICE_TYPES-cuda}"
fi
link="''${XDG_STATE_HOME:-$HOME/.local/state}/wallpaperpicker/shell"
ready() { qs -p "$link" ipc show 2>/dev/null | grep -q "^target wallpaper"; }
ensure() {
    if [[ -e $link ]] && ready; then
        [[ $(readlink "$link") == "$cfg" ]] && return
        qs -p "$link" kill >/dev/null 2>&1 || true
        for _ in {1..50}; do ready || break; sleep 0.1; done
    fi
    mkdir -p "''${link%/*}"; ln -sfn "$cfg" "$link"
    qs -p "$link" --no-duplicate --daemonize >/dev/null 2>&1 || true
    for _ in {1..100}; do ready && return; sleep 0.1; done
}' \
      --replace-fail 'start)     exec qs -p "$cfg" --no-duplicate ;;' \
                     'start)     mkdir -p "''${link%/*}"; ln -sfn "$cfg" "$link"
               exec qs -p "$link" --no-duplicate ;;' \
      --replace-fail 'toggle)    exec' 'toggle)    ensure; exec' \
      --replace-fail '    stop)      exec' '    refresh)   ensure ;;
    stop)      exec' \
      --replace-fail '    refresh)   ensure ;;' "$(cat ${./launcher-lock.bash})" \
      --replace-fail '#   wallpaperpicker log        its log' \
                     '#   wallpaperpicker log        its log
#   wallpaperpicker refresh    restart it if it is an older build than this
#   wallpaperpicker lock       lock the screen: the desktop theme lock, or
#                             Noctalia when no theme is on
#   wallpaperpicker lock preview [THEME]
#                             try a lock theme without locking (Esc leaves)
#   wallpaperpicker power      the power menu: the desktop theme scene, or
#                             Noctalia session menu when no theme is on
#   wallpaperpicker pet [on|off|toggle]
#                             the bar pet on Noctalia bar: switch it on or
#                             off; alone, open its hub
#   wallpaperpicker widgets screen [OUTPUT]
#                             move the desktop widgets to another screen
#                             (none: the largest)
#   wallpaperpicker pet screen [OUTPUT]
#                             move it to another screen (none: the largest)
#   wallpaperpicker disc on|off|toggle
#                             the workspace disc (niri)
#   wallpaperpicker themes     the desktop theme chooser, without the
#                             picker (Esc closes)
#   wallpaperpicker launcher   the app launcher (Ctrl+Tab inside it goes to
#                             the next style)
#   wallpaperpicker launcher style wheel|trie|catalogue
#                             pick its style from outside' \
      --replace-fail "sed -n '2,16p'" "sed -n '2,39p'" \
      --replace-fail 'list) exec' 'list) ensure; exec' \
      --replace-fail 'out=$(qs' 'ensure; out=$(qs' \
      --replace-fail 'wallhaven) exec' 'wallhaven) ensure; exec' \
      --replace-fail 'qs -p "$cfg"' 'qs -p "$link"' \
      --replace-fail '(run its install.sh)' '(broken package)'
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/wallpaperpicker $out/bin
    cp -r colors components extras modules scripts services settings shaders sounds utils shell.qml Lock.qml LockPreview.qml \
      $out/share/wallpaperpicker/
    install -Dm755 bin/kwepaperpicker $out/bin/wallpaperpicker
    substituteInPlace $out/bin/wallpaperpicker --subst-var out

    runHook postInstall
  '';

  # qs inherits this environment, and so do the scripts it runs. nixpkgs'
  # quickshell has no Qt Multimedia (video wallpapers) or image formats
  # (WebP), so those are added here. What they were before is kept for the
  # apps the launcher starts (scripts/launch-app).
  postFixup = ''
    wrapProgram $out/bin/wallpaperpicker \
      --run '[[ -n ''${WALLPAPERPICKER_WAS_PATH+set} ]] || for v in PATH FONTCONFIG_FILE QML_IMPORT_PATH QT_PLUGIN_PATH; do export "WALLPAPERPICKER_WAS_$v=''${!v-}"; done' \
      --set FONTCONFIG_FILE ${fontsConf} \
      --prefix PATH : ${lib.makeBinPath [ quickshell matugen ffmpeg curl python3 coreutils glib libnotify grim cava util-linux pipewire ]} \
      --prefix QML_IMPORT_PATH : ${qt6.qtmultimedia}/${qt6.qtbase.qtQmlPrefix} \
      --prefix QT_PLUGIN_PATH : ${qt6.qtmultimedia}/${qt6.qtbase.qtPluginPrefix} \
      --prefix QT_PLUGIN_PATH : ${qt6.qtimageformats}/${qt6.qtbase.qtPluginPrefix}
  '';

  # Read by home-module.nix, so its login re-apply uses the same scheme.
  # fontsConf: the same fonts for the SDDM theme (wallpaperpicker-sddm.nix).
  passthru = { inherit matugenScheme fontsConf; };

  meta = {
    description = "Swatch-deck wallpaper picker for Quickshell";
    homepage = "https://gitlab.com/theblackdon/qs-kwepaperpicker";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "wallpaperpicker";
  };
})
