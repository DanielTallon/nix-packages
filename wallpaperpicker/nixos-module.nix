# NixOS module: wallpaperpicker's themed lock screens as the SDDM login
# screen (wallpaperpicker-sddm.nix). Pair it with the Home Manager module's
# programs.wallpaperpicker.loginScreen.enable, which keeps the login folder
# in step with the desktop.
{ self }:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.wallpaperpicker.loginScreen;
  theme = self.packages.${pkgs.stdenv.hostPlatform.system}.wallpaperpicker-sddm.override {
    loginDir = cfg.dir;
    defaultUser = cfg.user;
    output = if cfg.output == null then "" else cfg.output;
  };
in
{
  options.programs.wallpaperpicker.loginScreen = {
    enable = lib.mkEnableOption ''
      the wallpaper picker's themed lock screen as SDDM's login screen. It
      shows the lock theme the desktop would (the desktop theme's own lock,
      else the lock screen's chosen one) over the current wallpaper, with a
      session chooser (F10) the lock themes don't have'';

    user = lib.mkOption {
      type = lib.types.str;
      example = "alice";
      description = ''
        Whose desktop the login screen follows: the one user who may write
        the login folder, from Home Manager's loginScreen sync.
      '';
    };

    output = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "DP-1";
      description = ''
        The monitor (connector name, as `niri msg outputs` or
        `kscreen-doctor -o` give it) whose login screen takes the keyboard.
        Each monitor shows the login screen, but only that one gets what
        you type. Null: the biggest one, in pixels. A click on another
        monitor still moves the keyboard there.
      '';
    };

    dir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/wallpaperpicker-login";
      description = "The login folder. Must match the Home Manager option's.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = config.services.displayManager.sddm.enable;
      message = "programs.wallpaperpicker.loginScreen needs SDDM (services.displayManager.sddm.enable).";
    }];

    # Readable by the greeter (the sddm user), writable by `user` only.
    systemd.tmpfiles.rules = [ "d ${cfg.dir} 0755 ${cfg.user} - -" ];

    # SDDM looks for themes in the system profile. Only the theme folder
    # goes there: the QML tree holds stand-in Quickshell and qs modules,
    # which on every program's QML path could shadow a real Quickshell
    # config's. SDDM gets that tree through extraPackages alone.
    environment.systemPackages = [
      (pkgs.runCommand "wallpaperpicker-sddm-theme" { } ''
        mkdir -p $out/share/sddm/themes
        ln -s ${theme}/share/sddm/themes/wallpaperpicker $out/share/sddm/themes/wallpaperpicker
      '')
    ];
    services.displayManager.sddm = {
      theme = "wallpaperpicker";
      extraPackages = [ theme ]; # its QML import tree
      settings = {
        Theme.CursorTheme = lib.mkDefault "breeze_cursors";
        # Replaces the module's own value, so that one is carried over.
        General.GreeterEnvironment = lib.mkForce (lib.concatStringsSep "," (
          lib.optional (config.services.displayManager.sddm.wayland.enable
            && config.services.displayManager.sddm.wayland.compositor == "kwin")
            "QT_WAYLAND_SHELL_INTEGRATION=layer-shell"
          ++ theme.greeterEnvironment
        ));
      };
    };
  };
}
