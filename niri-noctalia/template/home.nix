# Your settings. After changing them: niri-noctalia switch
# Monitors and keybinds aren't here: they're in ~/.config/niri/local.kdl, and
# apply as soon as you save.
{ pkgs, ... }:
{
  # What Super+B opens. For Brave from Flatpak:
  # niriNoctalia.browser = [ "flatpak" "run" "com.brave.Browser" ];

  # Audio visualizer along the bottom of a monitor. `niri msg outputs` shows
  # the name; width and height are the monitor's size divided by its scale.
  # niriNoctalia.visualizer = { output = "DP-1"; width = 2560; height = 1440; };

  # Use the distro's niri (26.04 or newer) instead of the patched one:
  # niriNoctalia.niriPackage = null;

  # More programs from nixpkgs:
  home.packages = with pkgs; [
  ];
}
