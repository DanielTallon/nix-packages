# A ready-made set of wallpapers: every variant, for each scheme and size.
#   nix build .#plymouth-nixos-chase.wallpapers
#   → result/share/backgrounds/nixos-chase/<scheme>/<variant>-<WxH>.png
#
# .override { settings = { schemes = [ … ]; sizes = [ … ]; }; } picks your own
# (either one; the other keeps its default). A scheme is
# "nixos" (the logo's own colours), a name from nixpkgs' base16-schemes, a
# scheme file, or an attrset of base00…base0F (Stylix's
# config.lib.stylix.colors works; give it a `slug` to name its folder).
{
  lib,
  runCommand,
  nixos-chase-wallpaper,
  # One attrset rather than separate arguments: callPackage would fill
  # `schemes` with a nixpkgs package of that name.
  settings ? { },
}:
let
  defaults.schemes = [
    "nixos"
    "nord"
    "catppuccin-mocha"
    "gruvbox-dark-medium"
    "tokyo-night-dark"
    "dracula"
    "rose-pine"
    "everforest"
    "kanagawa"
  ];
  defaults.sizes = [
    "1920x1080"
    "2560x1440"
    "3840x2160"
  ];
  inherit (defaults // settings) schemes sizes;

  # name: the folder; arg: what the command is given.
  scheme =
    s:
    if lib.isAttrs s then
      {
        name = s.slug or "custom";
        arg = builtins.toFile "scheme.json" (
          builtins.toJSON (lib.filterAttrs (k: _: builtins.match "base0[0-9A-F]" k != null) s)
        );
      }
    else if lib.isPath s then
      {
        name = lib.removeSuffix ".json" (lib.removeSuffix ".yaml" (baseNameOf s));
        arg = "${s}"; # copied to the store, so the build can read it
      }
    else
      {
        name = s;
        arg = s;
      };

  # name, then the command's options
  variants = [
    [ "clean" "--style clean" ]
    [ "chase" "--style chase" ]
    [ "glitch" "--style glitch" ]
    [ "glitch-soft" "--style glitch --strength 0.45 --seed 3" ]
    [ "snowflake" "--style clean --snowflake --logo-height 0.40" ]
    [ "snowflake-glitch" "--style glitch --snowflake --logo-height 0.40 --strength 0.7" ]
  ];
in
runCommand "nixos-chase-wallpapers" { nativeBuildInputs = [ nixos-chase-wallpaper ]; } (
  lib.concatMapStrings (
    s:
    let
      sc = scheme s;
      dir = ''"$out"/share/backgrounds/nixos-chase/${lib.escapeShellArg sc.name}'';
    in
    ''
      mkdir -p ${dir}
    ''
    + lib.concatMapStrings (
      size:
      lib.concatMapStrings (v: ''
        nixos-chase-wallpaper ${lib.escapeShellArg sc.arg} ${dir}/${lib.escapeShellArg "${builtins.elemAt v 0}-${size}.png"} \
          --size ${lib.escapeShellArg size} ${builtins.elemAt v 1}
      '') variants
    ) sizes
  ) schemes
)
