# The commands niri's keybinds run (rice/config.kdl), beyond what niri has
# itself. `niri` is a list with the niri package, or empty to use the one in
# PATH.
#   app-volume     volume of the focused app (Mod+Alt+Up/Down/M)
#   screen-record  silent screen recording, on and off (Shift+Print). Needs
#                  gpu-screen-recorder in PATH: from the system, since it has to
#                  be allowed to capture the screen.
#   display-mode   projector modes: computer only, clone, extend, projector
#                  only (Mod+P)
{ pkgs, niri }:
{
  app-volume = pkgs.writeShellApplication {
    name = "app-volume";
    runtimeInputs = niri ++ (with pkgs; [ jq procps pipewire wireplumber gawk libnotify ]);
    text = builtins.readFile ./scripts/app-volume.sh;
  };
  screen-record = pkgs.writeShellApplication {
    name = "screen-record";
    runtimeInputs = niri ++ (with pkgs; [ jq procps libnotify coreutils ]);
    text = builtins.readFile ./scripts/screen-record.sh;
  };
  display-mode = pkgs.writeShellApplication {
    name = "display-mode";
    runtimeInputs = niri ++ (with pkgs; [ jq procps util-linux wl-mirror libnotify ]);
    text = builtins.readFile ./scripts/display-mode.sh;
  };
}
