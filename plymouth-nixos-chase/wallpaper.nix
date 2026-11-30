# nixos-chase-wallpaper: renders a wallpaper of the splash's logo in a base16
# colour scheme (nixpkgs' base16-schemes, or any scheme file), at any size.
#
#   nixos-chase-wallpaper nord                      # nixos-chase-nord-clean-1920x1080.png
#   nixos-chase-wallpaper dracula --style glitch --size 2560x1440
#   nixos-chase-wallpaper ./my-scheme.yaml out.png --snowflake
#   nixos-chase-wallpaper --list
#
# See logo-wallpaper.py for every option.
{
  lib,
  stdenvNoCC,
  python3,
  resvg,
  makeWrapper,
  base16-schemes,
  logo,
}:
let
  python = python3.withPackages (ps: [ ps.pillow ]);
in
stdenvNoCC.mkDerivation {
  pname = "nixos-chase-wallpaper";
  version = "1.0";
  dontUnpack = true;
  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    share=$out/share/nixos-chase-wallpaper
    install -Dm644 ${./logo-wallpaper.py} $share/logo-wallpaper.py
    install -Dm644 ${./logo-glitch.py} $share/logo-glitch.py
    install -Dm644 ${./logo-scheme.py} $share/logo-scheme.py
    install -Dm644 ${./LICENSE-MIT} $out/share/doc/nixos-chase-wallpaper/LICENSE-MIT
    makeWrapper ${python}/bin/python3 $out/bin/nixos-chase-wallpaper \
      --add-flags "-I $share/logo-wallpaper.py ${logo}" \
      --set NIXOS_CHASE_SCHEMES ${base16-schemes}/share/themes \
      --prefix PATH : ${lib.makeBinPath [ resvg ]}
  '';

  meta = {
    description = "Wallpapers of the NixOS logo from the nixos-chase splash, in any base16 colour scheme";
    homepage = "https://github.com/DanielTallon/nix-packages/tree/main/plymouth-nixos-chase";
    # Scripts: MIT. Logo artwork: CC BY 4.0 (NixOS branding), adapted (recoloured).
    license = with lib.licenses; [ mit cc-by-40 ];
    mainProgram = "nixos-chase-wallpaper";
    platforms = lib.platforms.linux;
  };
}
