# nixos-fuji-wallpaper: a snowy dusk at Mount Fuji with the NixOS snowflake
# for a moon, and a samurai on the shore who has it stitched into the cape.
#
#   nixos-fuji-wallpaper --size 2560x1440   # nixos-fuji-2560x1440.png
#
# See nixos-fuji-wallpaper.py for every option. `.wallpapers` is a ready-made
# set (wallpapers.nix).
{
  lib,
  stdenvNoCC,
  callPackage,
  python3,
  makeWrapper,
}:
let
  python = python3.withPackages (p: [
    p.numpy
    p.pillow
    p.pycairo
    p.scipy
  ]);
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "nixos-fuji-wallpaper";
  version = "1.0";
  dontUnpack = true;
  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall
    share=$out/share/nixos-fuji-wallpaper
    install -Dm644 ${./nixos-fuji-wallpaper.py} $share/nixos-fuji-wallpaper.py
    makeWrapper ${python}/bin/python3 $out/bin/nixos-fuji-wallpaper \
      --add-flags "-I $share/nixos-fuji-wallpaper.py"
    runHook postInstall
  '';

  passthru.wallpapers = callPackage ./wallpapers.nix {
    nixos-fuji-wallpaper = finalAttrs.finalPackage;
  };

  meta = {
    description = "Wallpaper of a samurai at snowy Mount Fuji, with the NixOS snowflake for a moon and stitched into the cape";
    homepage = "https://github.com/DanielTallon/nix-packages/tree/main/nixos-fuji-wallpaper";
    # Script: MIT. Logo artwork: CC BY 4.0 (NixOS branding), adapted (recolored, glow, reflection, embroidery).
    license = with lib.licenses; [
      mit
      cc-by-40
    ];
    mainProgram = "nixos-fuji-wallpaper";
    platforms = lib.platforms.linux;
  };
})
