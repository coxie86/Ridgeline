#!/bin/sh
set -eu
repo=coxie86/Ridgeline
out="${HOME}/Downloads/Ridgeline"
tag=$(gh release view --repo "$repo" --json tagName --jq .tagName)
printf '%s\n' "$tag" | grep -Eq '^v[0-9]+(\.[0-9]+){1,3}$' || exit 1
mkdir -p "$out"
dest="$out/$tag"
[ ! -e "$dest" ] || exit 0
tmp=$(mktemp -d "$out/.partial.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
asset="Ridgeline-3D-${tag#v}-Linux.zip"
gh release download "$tag" --repo "$repo" --pattern "$asset" --dir "$tmp"
unzip -tq "$tmp/$asset"
mv -Tn "$tmp" "$dest"
