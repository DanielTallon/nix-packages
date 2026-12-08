{
  lib,
  stdenv,
  fetchFromGitHub,
  aws-lc,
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
  libayatana-appindicator,
  libsoup_3,
  webkitgtk_4_1,
  gst_all_1,
  papirus-icon-theme,
  wrapGAppsHook3,
  ...
}:

# Based on olafkfreund/nixos-FlowTube's package.nix, built from upstream main.
stdenv.mkDerivation (finalAttrs: {
  pname = "flow-desktop";
  # Upstream main, which gets YouTube extraction fixes well before a release.
  # Bumped weekly by .github/workflows/update-flow-desktop.yml (./update.sh).
  version = "0.1.0-beta4-unstable-2026-12-07";

  src = fetchFromGitHub {
    owner = "Flow-Tube";
    repo = "Flow-Desktop";
    rev = "0e6bbb3825322c68ffc5221ba9e480d5213bd48f";
    hash = "sha256-4bI4nPLGDFDo8kk8AD8fH0N6LCEuatGzAn7jundTd+I=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) src pname version;
    pnpm = pnpm_11;
    fetcherVersion = 4;
    hash = "sha256-Rb5NeU7JDg9h3200j57dhU6NZTUCpx7hvViwMDwQkBs=";
  };

  cargoRoot = "src-tauri";
  buildAndTestSubdir = finalAttrs.cargoRoot;

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src cargoRoot;
    hash = "sha256-EdSo78PO3qZF8ZwE1OG904i6Fe6ETqFCa+ZeHwRrOQM=";
  };

  # No updater endpoints, and no signed updater artifacts (they need upstream's
  # signing key). At runtime the distro-managed marker (postInstall) keeps the
  # updater and the runtime flow:// registration off.
  postPatch = ''
    # The music tray loads AppIndicator by bare soname, both in Flow's probe and in
    # libappindicator-sys; point them at the store path.
    substituteInPlace $cargoDepsCopy/*/libappindicator-sys-*/src/lib.rs src-tauri/src/services/music_tray.rs \
      --replace-fail "libayatana-appindicator3.so.1" "${libayatana-appindicator}/lib/libayatana-appindicator3.so.1"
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
    # aws-lc-sys (via rustls): nixpkgs' cargo hook makes it use the system AWS-LC.
    aws-lc
    glib-networking
    libayatana-appindicator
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
      $out/share/icons/hicolor/scalable/apps/flow-desktop.svg

    # Tells Flow the package manager owns updates: no in-app updater, and no
    # runtime flow:// handler (it would point at the unwrapped store binary; the
    # packaged Flow.desktop already declares the scheme).
    touch $out/lib/Flow/distro-managed
  '';

  # Point Flow at Node and its sidecar scripts in lib/Flow explicitly.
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
      --set-default FLOW_NSIG_SCRIPT $out/lib/Flow/sidecar/nsig.cjs
      --prefix PATH : ${lib.makeBinPath [ gst_all_1.gstreamer ]}
    )
  '';

  meta = {
    description = "Privacy-respecting YouTube and YouTube Music desktop client";
    homepage = "https://github.com/Flow-Tube/Flow-Desktop";
    license = lib.licenses.gpl3Only;
    mainProgram = "flow-desktop";
    platforms = lib.platforms.linux;
  };
})
