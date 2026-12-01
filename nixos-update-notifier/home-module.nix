# Home Manager module for nixos-update-notifier: the package, its config file,
# and a user timer that checks for a new NixOS release a few minutes after you
# log in and once a day after that. Exposed as homeModules.nixos-update-notifier.
{ self }:
{ config, lib, pkgs, ... }:
let
  cfg = config.services.nixos-update-notifier;
  exe = lib.getExe cfg.package;
in
{
  options.services.nixos-update-notifier = {
    enable = lib.mkEnableOption "a notification when a new NixOS stable release is out, with a button that moves your flakes to it";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.nixos-update-notifier;
      defaultText = lib.literalExpression "nix-packages' nixos-update-notifier";
      description = "The nixos-update-notifier package.";
    };

    flakes = lib.mkOption {
      type = lib.types.listOf (lib.types.submodule {
        options = {
          path = lib.mkOption {
            type = lib.types.str;
            example = "~/.dotfiles";
            description = "Folder holding the flake.nix to move to the new release. A leading ~ is your home.";
          };
          commands = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            example = [ "nh os test" "nh os build -H laptop ." ];
            description = ''
              Commands run in that folder (in a login shell) after the inputs
              are moved. If one fails, flake.nix and flake.lock are put back.
            '';
          };
        };
      });
      default = [ ];
      description = "The flakes to watch, in the order they're upgraded and tested.";
    };

    terminal = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ (lib.getExe pkgs.xdg-terminal-exec) ];
      example = [ "ghostty" "-e" ];
      description = "Terminal the upgrade runs in, as a command the upgrade command line is appended to.";
    };

    onCalendar = lib.mkOption {
      type = lib.types.str;
      default = "daily";
      description = "When to check, besides a few minutes after login (systemd OnCalendar syntax).";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];

    xdg.configFile."nixos-update-notifier/config.json".text = builtins.toJSON {
      inherit (cfg) flakes terminal;
    };

    systemd.user.services.nixos-update-notifier = {
      Unit = {
        Description = "Check for a new NixOS stable release";
        After = [ "graphical-session.target" "network-online.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = "${exe} check";
      };
    };

    # Runs only while you're logged in to a desktop, since its whole job is a
    # notification with buttons.
    systemd.user.timers.nixos-update-notifier = {
      Unit = {
        Description = "Check for a new NixOS stable release";
        PartOf = [ "graphical-session.target" ];
      };
      Timer = {
        OnActiveSec = "5min";
        OnCalendar = cfg.onCalendar;
        RandomizedDelaySec = "10min";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
