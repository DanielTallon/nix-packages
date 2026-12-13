# A ready-made set: for each size, the still, the still without text, and the
# looping video; plus the 512 px fastfetch logo.
#   nix build .#nixos-glitch-wallpaper.wallpapers
#   → result/share/backgrounds/nixos-glitch/nixos-glitch-<WxH>{,-notext}.png
#     result/share/backgrounds/nixos-glitch/nixos-glitch-<WxH>.mp4
#     result/share/backgrounds/nixos-glitch/nixos-glitch-logo-512.png
#
# .override { settings = { sizes = [ … ]; videos = false; }; } picks your own
# (either one; the other keeps its default). Videos take most of the build
# time: 120 frames each, rendered in parallel.
{
  lib,
  runCommand,
  nixos-glitch-wallpaper,
  # One attrset rather than separate arguments, as in plymouth-nixos-chase.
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
runCommand "nixos-glitch-wallpapers" { nativeBuildInputs = [ nixos-glitch-wallpaper ]; } (
  ''
    dir="$out"/share/backgrounds/nixos-glitch
    mkdir -p "$dir"
    cd "$dir"
    nixos-glitch-wallpaper --logo
  ''
  + lib.concatMapStrings (
    size:
    let
      s = lib.escapeShellArg size;
    in
    ''
      nixos-glitch-wallpaper --size ${s}
      nixos-glitch-wallpaper --size ${s} --no-text nixos-glitch-${s}-notext.png
    ''
    + lib.optionalString videos ''
      nixos-glitch-wallpaper --size ${s} --video
    ''
  ) sizes
)
