# nixos-christmas-wallpaper: a Christmas live wallpaper, as a seamless 32 s
# loop at any size. Snow piles up on the NixOS snowflake until it spins and
# drops it; around it are a decorated tree, blinking lights and a cabin.
#
#   nixos-christmas-wallpaper --size 2560x1440           # nixos-christmas-2560x1440.mp4
#   nixos-christmas-wallpaper --size 2560x1440 --still   # nixos-christmas-2560x1440.png
#
# See nixos-christmas-wallpaper.py for every option. `.wallpapers` is a
# ready-made set (wallpapers.nix).
{
  lib,
  stdenvNoCC,
  callPackage,
  python3,
  ffmpeg-headless,
  makeWrapper,
}:
let
  python = python3.withPackages (p: [
    p.numba
    p.numpy
    p.pillow
    p.pycairo
    p.scipy
  ]);
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "nixos-christmas-wallpaper";
  version = "1.0";
  dontUnpack = true;
  nativeBuildInputs = [ makeWrapper ];

  # Frames are drawn in parallel processes, so each one gets a single thread.
  installPhase = ''
    share=$out/share/nixos-christmas-wallpaper
    install -Dm644 ${./nixos-christmas-wallpaper.py} $share/nixos-christmas-wallpaper.py
    makeWrapper ${python}/bin/python3 $out/bin/nixos-christmas-wallpaper \
      --add-flags "-I $share/nixos-christmas-wallpaper.py" \
      --set OMP_NUM_THREADS 1 \
      --set OPENBLAS_NUM_THREADS 1 \
      --prefix PATH : ${lib.makeBinPath [ ffmpeg-headless ]}
  '';

  passthru.wallpapers = callPackage ./wallpapers.nix {
    nixos-christmas-wallpaper = finalAttrs.finalPackage;
  };

  meta = {
    description = "Christmas live wallpaper: snow piles up on the NixOS snowflake until it spins and drops it";
    homepage = "https://github.com/DanielTallon/nix-packages/tree/main/nixos-christmas-wallpaper";
    # Script: MIT. Logo artwork: CC BY 4.0 (NixOS branding), adapted (recolored, animated).
    license = with lib.licenses; [
      mit
      cc-by-40
    ];
    mainProgram = "nixos-christmas-wallpaper";
    platforms = lib.platforms.linux;
  };
})
