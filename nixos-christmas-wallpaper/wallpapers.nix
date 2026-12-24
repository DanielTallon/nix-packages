# A ready-made set: for each size, the looping video and a still.
#   nix build .#nixos-christmas-wallpaper.wallpapers
#   → result/share/backgrounds/nixos-christmas/nixos-christmas-<WxH>.{mp4,png}
#
# .override { settings = { sizes = [ … ]; videos = false; }; } picks your own
# (either one; the other keeps its default). Videos take most of the build
# time: 960 frames each.
{
  lib,
  runCommand,
  nixos-christmas-wallpaper,
  # One attrset rather than separate arguments, as in nixos-glitch-wallpaper.
  settings ? { },
}:
let
  defaults = {
    sizes = [
      "1920x1080"
      "2560x1440"
      "3440x1440"
      "3840x2160"
    ];
    videos = true;
  };
  inherit (defaults // settings) sizes videos;
in
runCommand "nixos-christmas-wallpapers" { nativeBuildInputs = [ nixos-christmas-wallpaper ]; } (
  ''
    dir="$out"/share/backgrounds/nixos-christmas
    mkdir -p "$dir"
    cd "$dir"
  ''
  + lib.concatMapStrings (
    size:
    let
      s = lib.escapeShellArg size;
    in
    ''
      nixos-christmas-wallpaper --size ${s} --still
    ''
    + lib.optionalString videos ''
      nixos-christmas-wallpaper --size ${s} --jobs "$NIX_BUILD_CORES"
    ''
  ) sizes
)
