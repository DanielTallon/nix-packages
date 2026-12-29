{
    description = "Standalone Nix packages: lgl-papercutter, kenku-fm, boot-gardener, nixed-error, wallpaperpicker, flow-desktop, photo2scan, plymouth-nixos-chase, nixos-update-notifier, jopdf, nixos-chase-wallpaper, nixos-glitch-wallpaper, nixos-christmas-wallpaper, nixos-fuji-wallpaper, noctalia-vinyl, niri-noctalia";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    flake-utils.url = "github:numtide/flake-utils";
    # OpenGL wrapper for running wallpaperpicker outside NixOS
    # (wallpaperpicker-nixgl). Only its expressions are used, built with
    # this flake's nixpkgs, so it brings in no inputs of its own.
    nixgl = {
      url = "github:nix-community/nixGL";
      flake = false;
    };
    # For the Niri + Noctalia desktop on other distros (niri-noctalia/).
    # Same release as nixpkgs above; move both together.
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, flake-utils, nixgl, home-manager }:
    let
      # brave-origin and proton-wineland moved to nixpkgs in December 2026.
      # Their old names still work for a while: they give the nixpkgs package
      # and print a warning naming the replacement. Remove after 2027-03.
      movedToNixpkgs = pkgs: old: new: pkg:
        pkgs.lib.warn "github:DanielTallon/nix-packages: ${old} is in nixpkgs now; use pkgs.${new} instead. This name goes away after March 2027." pkg;
      # nixpkgs' Wineland, renamed to "Proton-Wineland" in Steam like the old
      # package, so games keep their compatibility tool setting.
      winelandAliases = pkgs: {
        proton-wineland = movedToNixpkgs pkgs "proton-wineland"
          ''proton-wineland-v3-bin.overrideAttrs { steamDisplayName = "Proton-Wineland"; }''
          (pkgs.proton-wineland-v3-bin.overrideAttrs { steamDisplayName = "Proton-Wineland"; });
        proton-wineland-x86_64 = movedToNixpkgs pkgs "proton-wineland-x86_64"
          ''proton-wineland-bin.overrideAttrs { steamDisplayName = "Proton-Wineland"; }''
          (pkgs.proton-wineland-bin.overrideAttrs { steamDisplayName = "Proton-Wineland"; });
      };
    in
    flake-utils.lib.eachDefaultSystem (system:
      let
       pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [ "kenku-fm" "jopdf" ];
      };
       wallpaperpicker = pkgs.callPackage ./wallpaperpicker/wallpaperpicker.nix { };
       # Mesa drivers (Intel, AMD, nouveau). NVIDIA's proprietary driver needs
       # nixGL's impure auto-detection instead; see the README.
       nixGLIntel = (import "${nixgl}/default.nix" {
         inherit pkgs;
         enable32bits = false;
         enableIntelX86Extensions = system == "x86_64-linux";
       }).nixGLIntel;
      in
      {
        # `nix run .#lgl-papercutter` / `nix profile install .#kenku-fm`
        # `nix run .#boot-gardener` also works directly -- no separate
        # `apps` output needed, since its meta.mainProgram matches its bin.
        # — each package is independent, installing one never pulls in the other.
        packages = {
            lgl-papercutter = pkgs.callPackage ./lgl-papercutter/lgl-papercutter.nix { };
            kenku-fm = pkgs.callPackage ./kenku-fm/kenku-fm.nix { };
            boot-gardener = pkgs.callPackage ./boot-gardener/boot-gardener.nix { };
            nixed-error = pkgs.callPackage ./nixed-error/nixed-error.nix { };
            inherit wallpaperpicker;
            # Its themed lock screens as an SDDM login theme.
            wallpaperpicker-sddm = pkgs.callPackage ./wallpaperpicker/wallpaperpicker-sddm.nix { inherit wallpaperpicker; };
            # The same picker, run through nixGL, for Nix on other distros.
            wallpaperpicker-nixgl = pkgs.writeShellScriptBin "wallpaperpicker" ''
              exec ${nixGLIntel}/bin/nixGLIntel ${nixpkgs.lib.getExe wallpaperpicker} "$@"
            '';
            flow-desktop = pkgs.callPackage ./flow-desktop/flow-desktop.nix { };
            photo2scan = pkgs.callPackage ./photo2scan/photo2scan.nix { };
            nti = pkgs.callPackage ./nti/nti.nix { };
            nixos-update-notifier = pkgs.callPackage ./nixos-update-notifier/nixos-update-notifier.nix { };
            # Plymouth boot splash: NixOS logo with a chasing light (and a glitch variant).
            # Videos of each: `nix build .#plymouth-nixos-chase.videos`
            plymouth-nixos-chase = pkgs.callPackage ./plymouth-nixos-chase/package.nix { };
            plymouth-nixos-chase-glitch = pkgs.callPackage ./plymouth-nixos-chase/package.nix { settings.glitch = 2; };
            # Wallpapers of the splash's logo in any base16 colour scheme.
            # A ready-made set: `nix build .#plymouth-nixos-chase.wallpapers`
            nixos-chase-wallpaper = (pkgs.callPackage ./plymouth-nixos-chase/package.nix { }).wallpaper;
            # Cyberpunk glitch NixOS wallpapers: stills, looping video, fastfetch logo.
            # A ready-made set: `nix build .#nixos-glitch-wallpaper.wallpapers`
            nixos-glitch-wallpaper = pkgs.callPackage ./nixos-glitch-wallpaper/package.nix { };
            # Christmas live wallpaper: snow piles up on the snowflake, which spins to drop it.
            # A ready-made set: `nix build .#nixos-christmas-wallpaper.wallpapers`
            nixos-christmas-wallpaper = pkgs.callPackage ./nixos-christmas-wallpaper/package.nix { };
            # Samurai at snowy Mount Fuji, the snowflake for a moon and on the cape; a still.
            # A ready-made set: `nix build .#nixos-fuji-wallpaper.wallpapers`
            nixos-fuji-wallpaper = pkgs.callPackage ./nixos-fuji-wallpaper/package.nix { };
            # Noctalia plugin: media player panel with a turning record and an equalizer.
            noctalia-vinyl = pkgs.callPackage ./noctalia-vinyl/package.nix { };
        } // nixpkgs.lib.optionalAttrs (builtins.elem system [ "x86_64-linux" "aarch64-linux" ]) {
            # Moved to nixpkgs; this name now gives the nixpkgs package, with a warning.
            brave-origin = movedToNixpkgs pkgs "brave-origin" "brave-origin" pkgs.brave-origin;
        } // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
            inherit (winelandAliases pkgs) proton-wineland proton-wineland-x86_64;
            # JOPDF PDF editor, from the official .deb (unfree, amd64 only).
            jopdf = pkgs.callPackage ./jopdf/jopdf.nix { };
            # Sets up my Niri + Noctalia desktop on other distros.
            niri-noctalia = import ./niri-noctalia/cli.nix { inherit pkgs; };
            # Its patched niri, here so cachix.yml builds it and nobody has to
            # compile it.
            niri-patched = import ./niri-noctalia/niri.nix { inherit pkgs; };
        };

        # The whole desktop for a made-up user, with every option set. My
        # dotfiles' sync-rice.sh builds it after copying new rice files here.
        checks = nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
            niri-noctalia = (self.lib.niriNoctaliaHome {
              username = "someone";
              modules = [{
                niriNoctalia.browser = [ "flatpak" "run" "com.brave.Browser" ];
                niriNoctalia.visualizer = { output = "DP-1"; width = 2560; height = 1440; };
              }];
            }).activationPackage;
        };
      }
    ) // {
      # Overlay-style consumption: add this to your own `pkgs` and all
      # packages become ordinary attributes (pkgs.lgl-papercutter, etc.).
      # Home Manager module: programs.wallpaperpicker (package, autostart,
      # Plasma shortcut, matugen colors). See wallpaperpicker/home-module.nix.
      homeModules.wallpaperpicker = import ./wallpaperpicker/home-module.nix { inherit self; };
      # NixOS module: programs.wallpaperpicker.loginScreen, the picker's lock
      # screens as SDDM's login screen. See wallpaperpicker/nixos-module.nix.
      nixosModules.wallpaperpicker-login = import ./wallpaperpicker/nixos-module.nix { inherit self; };

      # Home Manager module: services.nixos-update-notifier, a user timer that
      # notifies when a new NixOS release is out. See nixos-update-notifier/.
      homeModules.nixos-update-notifier = import ./nixos-update-notifier/home-module.nix { inherit self; };

      # My Niri + Noctalia desktop for other distros. The module, the whole
      # configuration made with it, and the parts my NixOS config uses too.
      # See niri-noctalia/.
      homeModules.niri-noctalia = import ./niri-noctalia/home-module.nix { inherit self; };
      lib.niriNoctaliaHome = import ./niri-noctalia/home-configuration.nix { inherit self nixpkgs home-manager; };
      lib.niriNoctalia = {
        niri = import ./niri-noctalia/niri.nix;
        widthTools = import ./niri-noctalia/width-tools.nix;
        tools = import ./niri-noctalia/tools.nix;
      };

      # A starter Home Manager flake for other distros, set up with the picker:
      # nix flake init -t github:DanielTallon/nix-packages#wallpaperpicker-home
      templates.wallpaperpicker-home = {
        path = ./wallpaperpicker/home-template;
        description = "Home Manager on a distro other than NixOS, with wallpaperpicker";
      };

      overlays.default = final: prev: {
        lgl-papercutter = final.callPackage ./lgl-papercutter/lgl-papercutter.nix { };
        kenku-fm = final.callPackage ./kenku-fm/kenku-fm.nix { };
        boot-gardener = final.callPackage ./boot-gardener/boot-gardener.nix { };
        nixed-error = final.callPackage ./nixed-error/nixed-error.nix { };
        wallpaperpicker = final.callPackage ./wallpaperpicker/wallpaperpicker.nix { };
        wallpaperpicker-sddm = final.callPackage ./wallpaperpicker/wallpaperpicker-sddm.nix { };
        flow-desktop = final.callPackage ./flow-desktop/flow-desktop.nix { };
        photo2scan = final.callPackage ./photo2scan/photo2scan.nix { };
        nti = final.callPackage ./nti/nti.nix { };
        nixos-update-notifier = final.callPackage ./nixos-update-notifier/nixos-update-notifier.nix { };
        plymouth-nixos-chase = final.callPackage ./plymouth-nixos-chase/package.nix { };
        plymouth-nixos-chase-glitch = final.callPackage ./plymouth-nixos-chase/package.nix { settings.glitch = 2; };
        nixos-chase-wallpaper = (final.callPackage ./plymouth-nixos-chase/package.nix { }).wallpaper;
        nixos-glitch-wallpaper = final.callPackage ./nixos-glitch-wallpaper/package.nix { };
        nixos-christmas-wallpaper = final.callPackage ./nixos-christmas-wallpaper/package.nix { };
        nixos-fuji-wallpaper = final.callPackage ./nixos-fuji-wallpaper/package.nix { };
        noctalia-vinyl = final.callPackage ./noctalia-vinyl/package.nix { };
        # brave-origin is in nixpkgs under the same name, so the overlay
        # leaves it alone. The Wineland names point at nixpkgs, with a warning.
        jopdf = final.callPackage ./jopdf/jopdf.nix { };
      } // winelandAliases prev;
    };
}
