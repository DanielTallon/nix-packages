# JOPDF: a free PDF editor, converter and reader, repackaged from the
# official .deb. It bundles its own Qt 5 and most libraries under
# /opt/jopdf/lib; autoPatchelfHook only supplies the few it expects from the
# system (glibc, libstdc++, X11/xcb, GL, fontconfig, freetype, ...).
#
# Upstream serves the .deb from an unversioned URL, so the pinned hash
# breaks as soon as they publish a new release. The URL, version and hash
# live in sources.json, which update.sh (run daily by
# .github/workflows/update-jopdf.yml) keeps current.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  patchelfUnstable,
  e2fsprogs,
  fontconfig,
  freetype,
  gmp,
  libgpg-error,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  zlib,
}:

let
  sources = lib.importJSON ./sources.json;
in
stdenv.mkDerivation {
  pname = "jopdf";
  inherit (sources) version;

  src = fetchurl {
    inherit (sources) url hash;
  };

  nativeBuildInputs = [
    # JOPDF's split note sections make the default patchelf (0.15) fail with
    # "cannot normalize PT_NOTE segment"; 0.18 handles them.
    # auto-patchelf runs whichever patchelf is first on PATH.
    patchelfUnstable
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  # Prebuilt binaries: nothing to gain from stripping them.
  dontStrip = true;

  buildInputs = [
    stdenv.cc.cc.lib # libstdc++, libgcc_s
    e2fsprogs # libcom_err
    fontconfig
    freetype
    gmp
    libgpg-error
    libGL # libGL, libEGL
    libx11 # libX11, libX11-xcb
    libxcb
    zlib
  ];

  # Loaded with dlopen by the bundled Qt, so not in any NEEDED list.
  runtimeDependencies = [ libxcursor ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x $src .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/opt $out/bin
    cp -r opt/jopdf $out/opt/jopdf
    cp -r usr/share $out/share

    # Only Qt's xcb platform plugin is bundled, so force X11 (XWayland on a
    # Wayland session). Drop any system Qt plugin path: plugins from a
    # different Qt version crash the bundled Qt 5.
    makeWrapper $out/opt/jopdf/JOPDF $out/bin/jopdf \
      --set QT_QPA_PLATFORM xcb \
      --unset QT_PLUGIN_PATH \
      --unset QML2_IMPORT_PATH

    substituteInPlace $out/share/applications/jopdf.desktop \
      --replace-fail "Exec=/opt/jopdf/JOPDF" "Exec=$out/bin/jopdf"

    runHook postInstall
  '';

  meta = {
    description = "Free PDF editor, converter and reader";
    homepage = "https://www.jopdf.com/";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "jopdf";
  };
}
