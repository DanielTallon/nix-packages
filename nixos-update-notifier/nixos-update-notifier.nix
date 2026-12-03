{ lib, stdenvNoCC, makeWrapper, bash, gitMinimal, jq, libnotify, xdg-utils, coreutils, gnused, gnugrep, gawk, diffutils, systemd }:

# The script sits next to this file. Nix itself is not wrapped in: it uses
# the nix already installed, so locking talks to your own daemon and config.
# gitMinimal: only `git ls-remote` and `git diff` are used, and full git
# brings perl along (for send-email and the like).
# systemd: systemd-run, so the upgrade terminal runs as its own unit and
# outlives the check service.
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "nixos-update-notifier";
  version = "0.1.0";

  src = ./nixos-update-notifier.sh;
  dontUnpack = true;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/libexec/nixos-update-notifier/nixos-update-notifier
    substituteInPlace $out/libexec/nixos-update-notifier/nixos-update-notifier \
      --subst-var-by version ${finalAttrs.version} \
      --subst-var-by self $out/bin/nixos-update-notifier
    patchShebangs $out/libexec/nixos-update-notifier/nixos-update-notifier
    makeWrapper $out/libexec/nixos-update-notifier/nixos-update-notifier $out/bin/nixos-update-notifier \
      --prefix PATH : ${lib.makeBinPath [ bash gitMinimal jq libnotify xdg-utils coreutils gnused gnugrep gawk diffutils systemd ]}
    runHook postInstall
  '';

  meta = {
    description = "Notices a new NixOS stable release and moves your flake's inputs to it in one click";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "nixos-update-notifier";
  };
})
