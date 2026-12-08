#!/usr/bin/env nix-shell
#!nix-shell -i bash -p git nix-update cacert
# Bump flow-desktop to Flow-Desktop's current main. Flow is pinned by rev in
# flow-desktop.nix, not a flake input, so `nh os switch --update` never moves it.
#
# The version is "<last v* tag>-unstable-<commit date>": nix-update's own
# --version=branch would take upstream's rolling "nightly" release as the tag.
# So this sets rev and version itself and lets nix-update refresh the source,
# pnpm and cargo hashes (--version=skip).
#
# Under GitHub Actions it also writes updated/old/new/version/commits to
# $GITHUB_OUTPUT for .github/workflows/update-flow-desktop.yml.
set -euo pipefail
cd "$(dirname "$0")/.."

file=flow-desktop/flow-desktop.nix
repo=https://github.com/Flow-Tube/Flow-Desktop

old=$(grep -oP '^    rev = "\K[0-9a-f]{40}(?=";)' "$file")

# History and tags only, no file contents.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git clone --quiet --filter=blob:none --no-checkout --single-branch --branch main "$repo" "$tmp"
new=$(git -C "$tmp" rev-parse HEAD)

output() { [[ -z ${GITHUB_OUTPUT:-} ]] || echo "$1=$2" >>"$GITHUB_OUTPUT"; }

if [[ $new == "$old" ]]; then
  echo "flow-desktop already at $new"
  output updated false
  exit 0
fi

tag=$(git -C "$tmp" describe --tags --match 'v*' --abbrev=0 "$new")
date=$(TZ=UTC git -C "$tmp" log -1 --date=format-local:%Y-%m-%d --format=%cd "$new")
version="${tag#v}-unstable-$date"
commits=$(git -C "$tmp" rev-list --count "$old..$new")

sed -i \
  -e "s|^    rev = \"$old\";|    rev = \"$new\";|" \
  -e "s|^  version = \"[^\"]*\";|  version = \"$version\";|" \
  "$file"
nix-update --flake --version=skip flow-desktop

echo "flow-desktop: $old -> $new ($version, $commits commits)"
output updated true
output old "$old"
output new "$new"
output version "$version"
output commits "$commits"
