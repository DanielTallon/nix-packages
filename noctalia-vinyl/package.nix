{
  lib,
  stdenvNoCC,
  pipewire,
  wireplumber,
  cava,
  systemd,
}:

# A Noctalia plugin, not a program: $out/share/noctalia/plugins/vinyl is the
# plugin directory, ready to be a Noctalia `path` plugin source.
stdenvNoCC.mkDerivation {
  pname = "noctalia-vinyl";
  version = "0.1.0";

  src = ./plugin;

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    dir=$out/share/noctalia/plugins/vinyl
    mkdir -p $dir
    cp -r . $dir
    substituteInPlace $dir/lib/paths.luau \
      --replace-fail '"@pipewire@"' '"${lib.getExe' pipewire "pipewire"}"' \
      --replace-fail '"@pwCli@"' '"${lib.getExe' pipewire "pw-cli"}"' \
      --replace-fail '"@wpctl@"' '"${lib.getExe' wireplumber "wpctl"}"' \
      --replace-fail '"@cava@"' '"${lib.getExe cava}"' \
      --replace-fail '"@busctl@"' '"${lib.getExe' systemd "busctl"}"'
    runHook postInstall
  '';

  meta = {
    description = "Noctalia plugin: a media player panel with a turning record and a ten band equalizer";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
