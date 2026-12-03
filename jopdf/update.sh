#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq dpkg cacert
# Bump jopdf/sources.json to whatever .deb JOPDF currently serves.
# The download URL never changes between releases and there is no version
# index, so this first compares the file's ETag (a HEAD request, nothing
# downloaded). Only when it differs is the .deb fetched into the store,
# hashed, and its version read from the package's own control file.
set -euo pipefail
cd "$(dirname "$0")"

url=$(jq -r .url sources.json)
current=$(jq -r .version sources.json)
current_etag=$(jq -r .etag sources.json)

etag=$(curl -fsSIL "$url" | tr -d '\r' | awk -F': ' 'tolower($1) == "etag" {e = $2} END {print e}')
[[ -n $etag ]] || { echo "no ETag from $url" >&2; exit 1; }
if [[ $etag == "$current_etag" ]]; then
  echo "jopdf already at $current"
  exit 0
fi

mapfile -t prefetch < <(nix-prefetch-url --print-path "$url")
hash=$(nix hash convert --hash-algo sha256 --to sri "${prefetch[0]}")
version=$(dpkg-deb -f "${prefetch[1]}" Version)
[[ -n $version ]] || { echo "no Version in the .deb" >&2; exit 1; }

jq --arg version "$version" --arg hash "$hash" --arg etag "$etag" \
  '.version = $version | .hash = $hash | .etag = $etag' sources.json >sources.json.tmp
mv sources.json.tmp sources.json
echo "jopdf: $current -> $version"
