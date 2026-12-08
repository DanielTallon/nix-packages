{
  lib,
  stdenv,
  fetchFromGitHub,
  cargo-tauri,
  jq,
  moreutils,
  nodejs_22,
  nodejs-slim_22,
  openssl,
  pkg-config,
  pnpm_11,
  fetchPnpmDeps,
  pnpmConfigHook,
  rustPlatform,
  glib-networking,
  libsoup_3,
  webkitgtk_4_1,
  gst_all_1,
  papirus-icon-theme,
  wrapGAppsHook3,
  ...
}:

# Based on olafkfreund/nixos-FlowTube's package.nix, built from upstream main
# with a local patch on top.
stdenv.mkDerivation (finalAttrs: {
  pname = "flow-desktop";
  # Unreleased main: adds 1–0 number-key seeking (10%–90% / start).
  # Go back to a tag once a release past 0.1.0-beta2 lands.
  version = "0.1.0-beta2-unstable-2026-10-16";

  src = fetchFromGitHub {
    owner = "Flow-Tube";
    repo = "Flow-Desktop";
    rev = "79e6e33d7a084d86eb3912d99c0e1ddd4001afda";
    hash = "sha256-irOQwyN7fZ+x4KAZ0oHzMBgRwgYaM/IAaBwTFjRUB/I=";
  };

  patches = [
    # Local: thumbnail preview above the seekbar while hovering/scrubbing,
    # from YouTube's storyboard sprite sheets.
    ./flow-desktop-storyboard-preview.patch
    # Local: play music straight from the <audio> element unless the EQ is on.
    # WebKitGTK's WebAudio output goes silent on the AirPods (A2DP/AAC sink)
    # while plain media playback works.
    ./flow-desktop-webaudio-only-for-eq.patch
    # Local: reload button next to Back/Forward, plus F5 and Ctrl+R, like a
    # browser. Full page reload, as upstream's error screen already does.
    ./flow-desktop-reload-button.patch
    # Local: browser-style tabs, each with its own Back/Forward history. Tab
    # strip under the top bar; Ctrl+T/W, Ctrl+Shift+T, Ctrl+Tab, Ctrl+1–9;
    # middle-click or Ctrl+click opens a page in a background tab. Applies on
    # top of the reload-button patch.
    ./flow-desktop-tabs.patch
    # Local: mouse wheel over the video scrolls the page. The docked player and
    # the miniplayer are fixed frames over the page, outside its scroll
    # container, so the wheel went nowhere; hand it to what scrolls behind.
    ./flow-desktop-wheel-over-player.patch
  ];

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) src pname version;
    pnpm = pnpm_11;
    fetcherVersion = 4;
    hash = "sha256-hp9b18owh2ZUmmq3TQE7YIMQvZOK4O5lpjjqzbjL7Pc=";
  };

  cargoRoot = "src-tauri";
  buildAndTestSubdir = finalAttrs.cargoRoot;

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src cargoRoot;
    hash = "sha256-uVan96AAbuID7DW6R60IfWFM6lTSU8aDaszr80TrHxA=";
  };

  # The in-app updater would try to replace a read-only store path. Runtime flow://
  # registration would write a desktop entry pointing at the store path of the
  # unwrapped binary; the packaged Flow.desktop already declares the scheme.
  postPatch = ''
    substituteInPlace src-tauri/src/lib.rs \
      --replace-fail '#[cfg(any(target_os = "linux", all(debug_assertions, windows)))]' \
                     '#[cfg(all(debug_assertions, windows))]'
    jq '.plugins.updater.endpoints = [ ] | .bundle.createUpdaterArtifacts = false' \
      src-tauri/tauri.conf.json | sponge src-tauri/tauri.conf.json
  '';

  nativeBuildInputs = [
    cargo-tauri.hook
    jq
    moreutils
    nodejs_22
    pkg-config
    pnpmConfigHook
    pnpm_11
    rustPlatform.cargoSetupHook
    wrapGAppsHook3
  ];

  buildInputs = [
    glib-networking
    libsoup_3
    openssl
    webkitgtk_4_1
  ]
  # WebKitGTK decodes video through the system GStreamer plugins.
  ++ (with gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-plugins-ugly
    gst-libav
  ]);

  env.OPENSSL_NO_VENDOR = "1";

  # Upstream's Rust tests open sockets and write app data; the release build is the check.
  doCheck = false;

  # Local: use Papirus's YouTube icon instead of Flow's own. Copied (not linked)
  # so the theme stays a build-time-only input.
  postInstall = ''
    rm -r $out/share/icons/hicolor
    install -Dm644 ${papirus-icon-theme}/share/icons/Papirus/64x64/apps/youtube.svg \
      $out/share/icons/hicolor/scalable/apps/flow.svg
  '';

  # The binary only searches for its BotGuard sidecar next to itself, not in lib/Flow.
  # Local: keep WebKitGTK off NVDEC for H.264. nvh264dec outranks avdec_h264, and
  # its frames reach the screen with uneven pacing (240p H.264 played visibly
  # jittery on an RTX 4070 SUPER); software decoding plays smoothly.
  # Local: decode H.264 with OpenH264, not avdec_h264. Since the GStreamer 1.28.9 /
  # FFmpeg 9.0.2 / WebKitGTK 2.54.3 bump, avdec_h264 fails inside WebKit's MSE
  # player ("Couldn't get codec frame", then "Failed to send data for decoding"):
  # green frame or endless spinner, audio only. It still decodes fine in a plain
  # gst-launch pipeline. Recheck avdec_h264 on the next gst-libav/WebKitGTK update.
  preFixup = ''
    gappsWrapperArgs+=(
      --set-default GST_PLUGIN_FEATURE_RANK nvh264dec:NONE,avdec_h264:NONE,openh264dec:PRIMARY
      --set-default FLOW_NODE ${lib.getExe nodejs-slim_22}
      --set-default FLOW_INTEGRITY_SCRIPT $out/lib/Flow/sidecar/integrity.cjs
      --prefix PATH : ${lib.makeBinPath [ gst_all_1.gstreamer ]}
    )
  '';

  meta = {
    description = "Privacy-respecting YouTube and YouTube Music desktop client";
    homepage = "https://github.com/Flow-Tube/Flow-Desktop";
    license = lib.licenses.gpl3Only;
    mainProgram = "flow";
    platforms = lib.platforms.linux;
  };
})
