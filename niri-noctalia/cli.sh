# niri-noctalia: sets up and maintains the Niri + Noctalia desktop on distros
# other than NixOS. First run: nix run github:DanielTallon/nix-packages#niri-noctalia
dir="${XDG_CONFIG_HOME:-$HOME/.config}/niri-noctalia"
cache_url="https://danieltallon.cachix.org"
cache_key="danieltallon.cachix.org-1:SZgjnye3onVT+RjHyc4LgDAhTVCJTf+9MZnSXxANFVs="
nix=(nix --extra-experimental-features "nix-command flakes")

usage() {
  cat <<EOF
Usage: niri-noctalia COMMAND
  setup             write the config to $dir and install it (the default)
  switch            apply changes made in $dir
  update            get the latest version and apply it
  system            the parts that need sudo: drivers, login entry, lock screen
  system --remove   undo those
  check-lock        check that the lock screen will accept your password
EOF
}

# The driver libraries from Nix must be the exact version of the loaded
# kernel module, so the version comes from the module itself.
detect_gpu() {
  local version hash answer
  if [ ! -r /sys/module/nvidia/version ]; then
    echo '{ nvidia = null; }' > "$dir/gpu.nix"
    return
  fi
  version="$(cat /sys/module/nvidia/version)"
  if grep -qsF "\"$version\"" "$dir/gpu.nix"; then return; fi
  # Asked once: later driver updates keep the answer.
  if ! grep -qs 'acceptLicense = true' "$dir/gpu.nix"; then
    echo "Apps from Nix need their own copy of NVIDIA's driver libraries, under NVIDIA's license:"
    echo "  https://www.nvidia.com/content/DriverDownloads/licence.php?lang=us"
    read -rp "Do you accept it? [y/N] " answer
    if [[ "$answer" != [yY]* ]]; then
      echo "Stopping: without them Niri can't use your NVIDIA card." >&2
      exit 1
    fi
  fi
  echo "==> NVIDIA driver $version: getting its checksum (a few hundred MB, once per version)"
  hash="$("${nix[@]}" store prefetch-file --json \
    "https://download.nvidia.com/XFree86/Linux-x86_64/$version/NVIDIA-Linux-x86_64-$version.run" | jq -r .hash)"
  cat > "$dir/gpu.nix" <<EOF
# Written by niri-noctalia. Must match the installed NVIDIA driver.
{ nvidia = { version = "$version"; sha256 = "$hash"; acceptLicense = true; }; }
EOF
}

# Without the cache, niri and Ghostty compile from source.
offer_cache() {
  if "${nix[@]}" config show substituters | grep -qF "$cache_url"; then return; fi
  local conf=/etc/nix/nix.conf answer
  if grep -qs 'nix\.custom\.conf' "$conf"; then conf=/etc/nix/nix.custom.conf; fi
  echo "Ready-made builds of niri and Ghostty are at $cache_url."
  echo "Using them means trusting DanielTallon's builds system-wide. Without them"
  echo "both compile here, which takes a while and several GB of memory."
  read -rp "Add that cache to $conf (needs sudo)? [y/N] " answer
  if [[ "$answer" != [yY]* ]]; then return; fi
  # Not every Nix install creates /etc/nix.
  sudo mkdir -p "$(dirname "$conf")"
  printf '\nextra-substituters = %s\nextra-trusted-public-keys = %s\n' "$cache_url" "$cache_key" \
    | sudo tee -a "$conf" > /dev/null
  # A single-user Nix install has no daemon.
  if systemctl cat nix-daemon.service > /dev/null 2>&1; then
    sudo systemctl restart nix-daemon.service
  fi
}

apply() {
  local result
  detect_gpu
  echo "==> Building"
  result="$("${nix[@]}" build --no-link --print-out-paths \
    "path:$dir#homeConfigurations.default.activationPackage")"
  echo "==> Installing (files in the way are kept as *.before-niri-noctalia)"
  HOME_MANAGER_BACKUP_EXT=before-niri-noctalia "$result/activate"
}

need_setup() {
  if [ ! -e "$dir/flake.nix" ]; then
    echo "Not set up yet. Run: niri-noctalia setup" >&2
    exit 1
  fi
}

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this as your normal user; it asks for sudo when it needs it." >&2
  exit 1
fi

case "${1:-setup}" in
  setup)
    if [ -e /etc/NIXOS ]; then
      echo "This is for other distros. For NixOS, see github:DanielTallon/nixed." >&2
      exit 1
    fi
    if [ ! -e "$dir/flake.nix" ]; then
      if [ -e "${XDG_STATE_HOME:-$HOME/.local/state}/home-manager/gcroots/current-home" ]; then
        echo "You already use Home Manager, and this would replace that setup. Import" >&2
        echo "homeModules.niri-noctalia into it instead (see the nix-packages README)." >&2
        exit 1
      fi
      mkdir -p "$dir"
      sed -e "s|@username@|$(id -un)|" -e "s|@home@|$HOME|" "$NN_TEMPLATE/flake.nix" > "$dir/flake.nix"
      cp --no-preserve=mode "$NN_TEMPLATE/home.nix" "$dir/home.nix"
      echo "==> Wrote $dir"
    fi
    offer_cache
    apply
    echo
    echo "Installed. Next, in a new terminal:"
    echo "  niri-noctalia system"
    ;;
  switch) need_setup; apply ;;
  update)
    need_setup
    "${nix[@]}" flake update --flake "path:$dir"
    apply
    ;;
  system)
    if [ -z "$NN_SYSTEM" ]; then
      echo "Run setup first, then use the installed command: niri-noctalia system" >&2
      exit 1
    fi
    shift
    exec sudo "$NN_SYSTEM" "$@"
    ;;
  check-lock)
    if [ -z "$NN_CHECK_LOCK" ]; then
      echo "Run setup first, then use the installed command: niri-noctalia check-lock" >&2
      exit 1
    fi
    echo "Type your login password. Nothing is locked by this."
    if "$NN_CHECK_LOCK"; then
      echo "The lock screen will accept it."
    else
      echo "The lock screen would NOT accept your password. Don't lock the screen yet." >&2
      echo "If you typed it correctly, run: niri-noctalia system" >&2
      exit 1
    fi
    ;;
  -h | --help | help) usage ;;
  *) usage >&2; exit 1 ;;
esac
