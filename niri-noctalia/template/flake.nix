# Niri + Noctalia from github:DanielTallon/nix-packages. Your settings are in
# home.nix. After changing them: niri-noctalia switch
{
  inputs.nix-packages.url = "github:DanielTallon/nix-packages";

  outputs = { nix-packages, ... }: {
    homeConfigurations.default = nix-packages.lib.niriNoctaliaHome {
      username = "@username@";
      homeDirectory = "@home@";
      gpu = import ./gpu.nix; # written by niri-noctalia
      modules = [ ./home.nix ];
    };
  };
}
