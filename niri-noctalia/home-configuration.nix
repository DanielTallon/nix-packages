# lib.niriNoctaliaHome: a whole Home Manager configuration with the desktop.
# Called by the flake the setup command writes (template/flake.nix).
{ self, nixpkgs, home-manager }:
{ username, homeDirectory ? "/home/${username}", gpu ? { nvidia = null; }, modules ? [ ] }:
let
  inherit (nixpkgs) lib;
in
home-manager.lib.homeManagerConfiguration {
  # This flake's nixpkgs, so niri and Ghostty are the builds in its Cachix.
  pkgs = import nixpkgs {
    system = "x86_64-linux";
    # Only NVIDIA's driver libraries, for matching the distro's driver.
    # Its license is accepted by the user, when the setup command asks.
    config.allowUnfreePredicate = p: lib.hasPrefix "nvidia" (lib.getName p);
    config.nvidia.acceptLicense = gpu.nvidia != null && gpu.nvidia.acceptLicense or false;
  };
  modules = [
    self.homeModules.niri-noctalia
    {
      home = { inherit username homeDirectory; };
      targets.genericLinux.enable = true;
      targets.genericLinux.gpu.nvidia = lib.mkIf (gpu.nvidia != null) {
        enable = true;
        inherit (gpu.nvidia) version sha256;
      };
      niriNoctalia.enable = true;
    }
  ] ++ modules;
}
