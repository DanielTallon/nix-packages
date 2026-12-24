#!/bin/bash
# The parts of the Niri + Noctalia setup that live outside your home folder.
# Run through `niri-noctalia system` (or `system --remove` to undo it).
# Safe to run again; needed again after the graphics driver updates.
set -euo pipefail

# Not /usr/local/share: PikaOS's login screen does not list sessions from there.
session_file=/usr/share/wayland-sessions/niri-noctalia.desktop
old_session_file=/usr/local/share/wayland-sessions/niri-noctalia.desktop
tmpfiles=/etc/tmpfiles.d/niri-noctalia.conf
nvidia_profile=/etc/nvidia/nvidia-application-profiles-rc.d/50-niri-noctalia.json

if [ "$EUID" -ne 0 ]; then
  echo "This needs root: sudo $0 $*" >&2
  exit 1
fi
if [ -e /etc/NIXOS ]; then
  echo "This is for other distros. On NixOS it would replace the system's drivers." >&2
  exit 1
fi

if [ "${1:-}" = --remove ]; then
  rm -f "$session_file" "$old_session_file" "$nvidia_profile" "$tmpfiles" /run/wrappers/bin/unix_chkpwd
  # What Home Manager's GPU setup put in place.
  rm -f /etc/tmpfiles.d/non-nixos-gpu.conf /nix/var/nix/gcroots/non-nixos-gpu.conf \
    /etc/egl/egl_external_platform.d/*_nix_gpu.json /run/opengl-driver
  echo "Removed. Packages installed with apt were left in place."
  exit 0
fi

echo "==> Graphics drivers for apps from Nix"
@gpuSetup@

echo "==> Password check for the lock screen"
chkpwd=""
for f in /usr/sbin/unix_chkpwd /sbin/unix_chkpwd /usr/bin/unix_chkpwd; do
  if [ -x "$f" ]; then chkpwd="$f"; break; fi
done
if [ -z "$chkpwd" ]; then
  echo "unix_chkpwd not found, so the lock screen couldn't unlock. Stopping." >&2
  exit 1
fi
cat > "$tmpfiles" <<EOF
# Where programs from Nix look for the helper that checks passwords.
d /run/wrappers 0755 root root -
d /run/wrappers/bin 0755 root root -
L+ /run/wrappers/bin/unix_chkpwd - - - - $chkpwd
EOF
systemd-tmpfiles --create "$tmpfiles"

echo "==> Login screen entry"
mkdir -p "$(dirname "$session_file")"
rm -f "$old_session_file" # where earlier versions put it
cat > "$session_file" <<EOF
[Desktop Entry]
Name=Niri + Noctalia
Comment=Scrollable tiling desktop
Exec=@session@
Type=Application
DesktopNames=niri
EOF

nvidia="@nvidia@"
if [ -n "$nvidia" ]; then
  # From niri's NVIDIA notes: stops the driver holding on to freed memory.
  echo "==> NVIDIA memory setting for Niri"
  mkdir -p "$(dirname "$nvidia_profile")"
  cat > "$nvidia_profile" <<'EOF'
{
  "rules": [
    {
      "pattern": { "feature": "procname", "matches": "niri" },
      "profile": "Limit Free Buffer Pool On Wayland Compositors"
    }
  ],
  "profiles": [
    {
      "name": "Limit Free Buffer Pool On Wayland Compositors",
      "settings": [ { "key": "GLVidHeapReuseRatio", "value": 0 } ]
    }
  ]
}
EOF
fi

echo "==> Screen sharing and recording"
packages=(xdg-desktop-portal-gnome xdg-desktop-portal-gtk gpu-screen-recorder)
if command -v apt-get > /dev/null; then
  missing=()
  for p in "${packages[@]}"; do
    if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q '^install ok installed'; then
      continue
    elif apt-cache show "$p" > /dev/null 2>&1; then
      missing+=("$p")
    else
      echo "    $p isn't in this distro's packages; skipping it."
    fi
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    # Asks before installing. Look for anything it wants to REMOVE.
    apt-get install --no-install-recommends "${missing[@]}"
  fi
else
  echo "    Install these with your package manager: ${packages[*]}"
fi

echo
echo "Done. Next, before you lock the screen for the first time: niri-noctalia check-lock"
