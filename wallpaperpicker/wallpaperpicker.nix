{ lib, stdenvNoCC, fetchFromGitLab, makeWrapper, writeText, quickshell, qt6, matugen, ffmpeg, curl, python3, coreutils, glib, material-symbols, ...}:

# Upstream is qs-kwepaperpicker, a Quickshell config folder meant to live
# (writable) in ~/.config/kwepaperpicker. Here it is renamed wallpaperpicker,
# lives read-only in the store and is run with `qs -p`; the two files it
# writes at runtime (its settings and the matugen colour scheme) are moved to
# ~/.config/wallpaperpicker instead. An existing ~/.config/kwepaperpicker
# (from upstream's install.sh or an older build of this package) is moved
# there on first run, so existing settings carry over.
let
  # The system's fonts plus Material Symbols (the picker's icons), so the
  # icon font needn't be installed system-wide.
  fontsConf = writeText "wallpaperpicker-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <include ignore_missing="yes">/etc/fonts/fonts.conf</include>
      <dir>${material-symbols}/share/fonts</dir>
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
  # any of them, or a random one each time.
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
  patches = [
    ./trash-wallpaper.patch
    ./wipe-on-picker-screen.patch
    ./preview-on-peek.patch
    ./choose-transition.patch
    ./fill-mode.patch
    ./plasma-transitions.patch
    ./pixabay-videos.patch
  ];

  nativeBuildInputs = [ makeWrapper ];

  dontBuild = true;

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
    # they stop it and start this one instead.
    substituteInPlace bin/kwepaperpicker \
      --replace-fail 'cfg="''${XDG_CONFIG_HOME:-$HOME/.config}/wallpaperpicker"' \
                     'cfg="@out@/share/wallpaperpicker"
export WALLPAPERPICKER_STATE="''${XDG_CONFIG_HOME:-$HOME/.config}/wallpaperpicker"
old="''${XDG_CONFIG_HOME:-$HOME/.config}/kwepaperpicker"
[[ -d $old && ! -e $WALLPAPERPICKER_STATE ]] && mv "$old" "$WALLPAPERPICKER_STATE"
mkdir -p "$WALLPAPERPICKER_STATE/colors"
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
      --replace-fail 'wallhaven) exec' 'wallhaven) ensure; exec' \
      --replace-fail 'qs -p "$cfg"' 'qs -p "$link"' \
      --replace-fail '(run its install.sh)' '(broken package)'
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/wallpaperpicker $out/bin
    cp -r colors components extras modules scripts services settings shaders shell.qml \
      $out/share/wallpaperpicker/
    install -Dm755 bin/kwepaperpicker $out/bin/wallpaperpicker
    substituteInPlace $out/bin/wallpaperpicker --subst-var out

    runHook postInstall
  '';

  # qs inherits this environment, and so do the scripts it runs. nixpkgs'
  # quickshell has no Qt Multimedia (video wallpapers) or image formats
  # (WebP), so those are added here.
  postFixup = ''
    wrapProgram $out/bin/wallpaperpicker \
      --set FONTCONFIG_FILE ${fontsConf} \
      --prefix PATH : ${lib.makeBinPath [ quickshell matugen ffmpeg curl python3 coreutils glib ]} \
      --prefix QML_IMPORT_PATH : ${qt6.qtmultimedia}/${qt6.qtbase.qtQmlPrefix} \
      --prefix QT_PLUGIN_PATH : ${qt6.qtmultimedia}/${qt6.qtbase.qtPluginPrefix} \
      --prefix QT_PLUGIN_PATH : ${qt6.qtimageformats}/${qt6.qtbase.qtPluginPrefix}
  '';

  # Read by home-module.nix, so its login re-apply uses the same scheme.
  passthru = { inherit matugenScheme; };

  meta = {
    description = "Swatch-deck wallpaper picker for Quickshell";
    homepage = "https://gitlab.com/theblackdon/qs-kwepaperpicker";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "wallpaperpicker";
  };
})
