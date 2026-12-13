# nixos-glitch-wallpaper: cyberpunk glitch wallpapers of the NixOS snowflake,
# as stills, a looping video (the boot splash's chase and glitch bursts) and a
# small logo for fastfetch, at any size.
#
#   nixos-glitch-wallpaper --size 2560x1440            # nixos-glitch-2560x1440.png
#   nixos-glitch-wallpaper --size 3440x1440 --video    # nixos-glitch-3440x1440.mp4
#   nixos-glitch-wallpaper --logo                      # nixos-glitch-logo-512.png
#
# See nixos-glitch-wallpaper.py for every option. `.wallpapers` is a
# ready-made set (wallpapers.nix).
{
  lib,
  stdenvNoCC,
  callPackage,
  python3,
  librsvg,
  ffmpeg-headless,
  makeWrapper,
  makeFontsConf,
  jetbrains-mono,
  dejavu_fonts,
}:
let
  # The text asks for JetBrains Mono by name, so it comes from here rather
  # than from whatever is installed. (The text only uses glyphs it has; a
  # missing one would fall back to DejaVu, or to a system font outside a build.)
  fonts = makeFontsConf {
    fontDirectories = [
      jetbrains-mono
      dejavu_fonts
    ];
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "nixos-glitch-wallpaper";
  version = "1.0";
  dontUnpack = true;
  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    share=$out/share/nixos-glitch-wallpaper
    install -Dm644 ${./nixos-glitch-wallpaper.py} $share/nixos-glitch-wallpaper.py
    makeWrapper ${python3}/bin/python3 $out/bin/nixos-glitch-wallpaper \
      --add-flags "-I $share/nixos-glitch-wallpaper.py" \
      --set FONTCONFIG_FILE ${fonts} \
      --prefix PATH : ${
        lib.makeBinPath [
          librsvg
          ffmpeg-headless
        ]
      }
  '';

  passthru.wallpapers = callPackage ./wallpapers.nix {
    nixos-glitch-wallpaper = finalAttrs.finalPackage;
  };

  meta = {
    description = "Cyberpunk glitch wallpapers of the NixOS snowflake: stills, a looping video and a fastfetch logo";
    homepage = "https://github.com/DanielTallon/nix-packages/tree/main/nixos-glitch-wallpaper";
    # Script: MIT. Logo artwork: CC BY 4.0 (NixOS branding), adapted (restyled, glitched).
    license = with lib.licenses; [
      mit
      cc-by-40
    ];
    mainProgram = "nixos-glitch-wallpaper";
    platforms = lib.platforms.linux;
  };
})
