# A ready-made set, one PNG per size.
#   nix build .#nixos-fuji-wallpaper.wallpapers
#   → result/share/backgrounds/nixos-fuji/nixos-fuji-<WxH>.png
#
# .override { settings.sizes = [ … ]; } picks your own.
{
  lib,
  runCommand,
  nixos-fuji-wallpaper,
  # One attrset rather than separate arguments, as in nixos-glitch-wallpaper.
  settings ? { },
}:
let
  defaults.sizes = [
    "1920x1080"
    "2560x1440"
    "3440x1440"
    "3840x2160"
  ];
  inherit (defaults // settings) sizes;
in
runCommand "nixos-fuji-wallpapers" { nativeBuildInputs = [ nixos-fuji-wallpaper ]; } (
  ''
    dir="$out"/share/backgrounds/nixos-fuji
    mkdir -p "$dir"
    cd "$dir"
  ''
  + lib.concatMapStrings (size: ''
    nixos-fuji-wallpaper --size ${lib.escapeShellArg size}
  '') sizes
)
