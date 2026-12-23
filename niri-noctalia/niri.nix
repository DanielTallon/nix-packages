# Niri with two patches. Used by my NixOS config (github:DanielTallon/nixed) and
# by home-module.nix here.
#
# Backport of niri-wm/niri#3004 (merged 2026-10-19, after 26.04), which
# adds layout { fullscreen-backdrop-color }, with its default changed from
# black to transparent so fullscreen windows stay see-through (Ghostty).
# The default is patched instead of setting the key in config.kdl:
# an unpatched niri (an older generation, or a `test` build after a
# reboot) rejects the key and falls back to niri's default config, which
# drops every keybind in config.kdl.
# TODO: once nixpkgs ships a niri release newer than 26.04, drop this and
# put `fullscreen-backdrop-color "transparent"` in config.kdl's layout.
#
# The second patch is local: it keeps a closing window's animation fixed
# on screen instead of letting it scroll away when the view moves to the
# next window (see the note at the top of the patch). If a niri update
# fails to apply it, remove that line.
{ pkgs }:
pkgs.niri.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [
    (pkgs.fetchpatch {
      name = "niri-fullscreen-backdrop-color.patch";
      url = "https://github.com/niri-wm/niri/commit/58d213e6e910a825ecf374d3903ee5a3d71abaa2.patch";
      excludes = [ "docs/*" ];
      hash = "sha256-ostQeHGUwrustnccwC6xvIVyTpMK85yHNmvkMOA9ago=";
    })
    ./close-animation-stays-on-screen.patch
  ];
  postPatch = (old.postPatch or "") + ''
    substituteInPlace niri-config/src/layout.rs --replace-fail \
      'fullscreen_backdrop_color: Color::from_array_unpremul([0., 0., 0., 1.])' \
      'fullscreen_backdrop_color: Color::from_array_unpremul([0., 0., 0., 0.])'
    # parse()'s snapshot test checks that default too
    sed -i '/fullscreen_backdrop_color: Color {/,/}/ s/a: 1\.0,/a: 0.0,/' niri-config/src/lib.rs
    grep -A4 'fullscreen_backdrop_color: Color {' niri-config/src/lib.rs | grep -q 'a: 0.0,'
  '';
})
