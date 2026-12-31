# Niri with two patches. Used by my NixOS config (github:DanielTallon/nixed) and
# by home-module.nix here.
#
# 1. Fullscreen windows stay see-through (Ghostty). niri 26.12 has
# layout { fullscreen-backdrop-color }; for older versions (the 26.11 stable
# hosts are on 26.04) it's backported from niri-wm/niri#3004. Its default is
# changed from black to transparent on every version.
# The default is patched instead of setting the key in config.kdl:
# an unpatched niri 26.04 (an older generation, or a `test` build after a
# reboot) rejects the key and falls back to niri's default config, which
# drops every keybind in config.kdl.
# TODO: once every host is on 26.12 or newer, drop the backport and the default
# change, and put `fullscreen-backdrop-color "transparent"` in config.kdl's
# layout.
#
# 2. Local: a closing window's animation stays fixed on screen instead of
# scrolling away when the view moves to the next window (see the note at the
# top of the patch). It's the patch file plus the scrolling.rs line in
# postPatch. If a niri update breaks it, remove both.
{ pkgs }:
pkgs.niri.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ pkgs.lib.optional (pkgs.lib.versionOlder old.version "26.12")
    (pkgs.fetchpatch {
      name = "niri-fullscreen-backdrop-color.patch";
      url = "https://github.com/niri-wm/niri/commit/58d213e6e910a825ecf374d3903ee5a3d71abaa2.patch";
      excludes = [ "docs/*" ];
      hash = "sha256-ostQeHGUwrustnccwC6xvIVyTpMK85yHNmvkMOA9ago=";
    })
  ++ [
    ./close-animation-stays-on-screen.patch
  ];
  postPatch = (old.postPatch or "") + ''
    substituteInPlace niri-config/src/layout.rs --replace-fail \
      'fullscreen_backdrop_color: Color::from_array_unpremul([0., 0., 0., 1.])' \
      'fullscreen_backdrop_color: Color::from_array_unpremul([0., 0., 0., 0.])'
    # parse()'s snapshot test checks that default too
    sed -i '/fullscreen_backdrop_color: Color {/,/}/ s/a: 1\.0,/a: 0.0,/' niri-config/src/lib.rs
    grep -A4 'fullscreen_backdrop_color: Color {' niri-config/src/lib.rs | grep -q 'a: 0.0,'

    # Closing windows are kept in screen space (the patch above), so draw them
    # without the view position.
    substituteInPlace src/layout/scrolling.rs --replace-fail \
      'let view_rect = Rectangle::new(Point::from((self.view_pos(), 0.)), self.view_size);' \
      'let view_rect = Rectangle::new(Point::from((0., 0.)), self.view_size);'
  '';
})
