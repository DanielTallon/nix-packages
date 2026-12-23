# The niri-noctalia command. `system` and `checkLock` are scripts made for the
# user's own setup, so only the copy home-module.nix installs has them.
{ pkgs, system ? "", checkLock ? "" }:
pkgs.writeShellApplication {
  name = "niri-noctalia";
  runtimeInputs = [ pkgs.jq pkgs.coreutils pkgs.gnugrep pkgs.gnused ];
  runtimeEnv = {
    NN_TEMPLATE = "${./template}";
    NN_SYSTEM = "${system}";
    NN_CHECK_LOCK = "${checkLock}";
  };
  text = builtins.readFile ./cli.sh;
}
