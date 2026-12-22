# SDDM login theme made from wallpaperpicker's themed lock screens.
#
# The lock screens are Quickshell QML; SDDM runs plain Qt Quick. This copies
# the parts of the picker the lock needs into a QML import tree and adds
# stand-ins for the rest (sddm/):
#   - sddm/shim/Quickshell: the few Quickshell types the lock code uses
#     (Singleton, env(), FileView/JsonAdapter read-only, a clock, and inert
#     Process/IpcHandler);
#   - sddm/services: battery from sysfs, no media, no visualizer, no bar,
#     no compositor;
#   - sddm/LockContext.qml: the lock's shared state with SDDM's login in
#     place of PAM;
#   - sddm/Main.qml: the theme's entry point, plus a session chooser.
# The 16 themes themselves are the picker's, unchanged.
#
# The greeter can't read the user's home, so the wallpaper, matugen colors,
# theme choice and lock stats are read from `loginDir`, which the Home
# Manager module's loginScreen option keeps in sync.
#
# Install: services.displayManager.sddm.theme = "wallpaperpicker" and this in
# services.displayManager.sddm.extraPackages (for the QML tree), with
# QML_XHR_ALLOW_FILE_READ=1 and the picker's fonts in the greeter's
# environment (see passthru.greeterEnvironment).
{ lib, stdenvNoCC, wallpaperpicker, loginDir ? "/var/lib/wallpaperpicker-login", defaultUser ? "", output ? "" }:

stdenvNoCC.mkDerivation {
  pname = "wallpaperpicker-sddm";
  inherit (wallpaperpicker) version;

  src = ./sddm;
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    pick=${wallpaperpicker}/share/wallpaperpicker
    qml=$out/lib/qt-6/qml
    qs=$qml/qs
    mkdir -p $qs/modules $qs/services

    cp -r shim/Quickshell $qml/
    cp -r $pick/colors $pick/components $pick/shaders $qs/
    cp -r $pick/modules/lock $pick/modules/desktoptheme $qs/modules/
    for s in DesktopTheme LockScreen LockStats Heraldry; do
      cp $pick/services/$s.qml $qs/services/
    done
    chmod -R u+w $qml
    cp services/*.qml $qs/services/
    cp LockContext.qml $qs/modules/lock/LockContext.qml
    # Grabs the screen through Wayland; the login screen opens on the
    # wallpaper instead.
    rm $qs/modules/lock/ScreenCapture.qml

    substituteInPlace $qml/Quickshell/Quickshell.qml \
      --replace-fail @loginDir@ ${lib.escapeShellArg loginDir}

    # Quickshell makes each folder's qmldir on the fly; Qt needs them
    # written out. Files with `pragma Singleton` are singletons.
    find $qs -type d | while read -r dir; do
      ls "$dir"/*.qml >/dev/null 2>&1 || continue
      rel=''${dir#$qml/}
      {
        echo "module ''${rel//\//.}"
        for f in "$dir"/*.qml; do
          name=$(basename "$f" .qml)
          case "$name" in [A-Z]*) ;; *) continue ;; esac
          if grep -q '^pragma Singleton' "$f"; then
            echo "singleton $name 1.0 $name.qml"
          else
            echo "$name 1.0 $name.qml"
          fi
        done
      } > "$dir/qmldir"
    done

    theme=$out/share/sddm/themes/wallpaperpicker
    mkdir -p $theme
    cp Main.qml metadata.desktop $theme/
    # Who signs in when SDDM has no last user yet (a fresh install), and
    # the monitor that takes the keyboard (empty: the biggest).
    substituteInPlace $theme/Main.qml \
      --replace-fail '@defaultUser@' ${lib.escapeShellArg defaultUser} \
      --replace-fail '@output@' ${lib.escapeShellArg output}

    runHook postInstall
  '';

  passthru = {
    inherit loginDir;
    # For services.displayManager.sddm.settings.General.GreeterEnvironment:
    # file reads for the FileView stand-in, and the themes' fonts.
    greeterEnvironment = [
      "QML_XHR_ALLOW_FILE_READ=1"
      "FONTCONFIG_FILE=${wallpaperpicker.fontsConf}"
    ];
  };

  meta = wallpaperpicker.meta // {
    description = "SDDM login theme from wallpaperpicker's themed lock screens";
  };
}
