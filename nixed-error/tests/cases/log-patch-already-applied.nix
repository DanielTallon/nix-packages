# mode: build
# Your own patch is already in the source after an update (seen in ~/.dotfiles 2026-12-31: niri 26.12 includes
# niri-fullscreen-backdrop-color.patch). patch says "Reversed (or previously applied)" and "hunks ignored", never
# "error" or "FAILED", so the re-check called the build interrupted.
# expect: build-failure
# expect-output: Why the build failed: A patch is no longer needed
# expect-output: Whose: Your config
# expect-output: The failing patch, `merged.patch`, is yours: you add it to `hello` on hosts/case.nix, line 18
# expect-output: Take the patch out of line 18.
{ pkgs, ... }:
let
  # not the failed package, though its name starts with it (cyber-sounds.nix's "niri-sounds" was blamed for niri)
  other = pkgs.writeShellScriptBin "hello-sounds" "";
  pkg = pkgs.hello;
in
{
  system.build.nixedErrorCase = pkg.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ (pkgs.writeText "merged.patch" ''
      --- a/demo.txt
      +++ b/demo.txt
      @@ -1,2 +1,3 @@
       first
      +added upstream
       last
    '') ];
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ other ];
    prePatch = "printf 'first\\nadded upstream\\nlast\\n' > demo.txt";
  });
}
