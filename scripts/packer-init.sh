#!/usr/bin/env bash
# packer init, with a fallback for the qemu plugin.
#
# packer init needs the plugin index of releases.hashicorp.com. From some
# GitHub runners that lookup fails every time; packer then falls back to the
# GitHub release, which has no files since 1.1.4 (404). In that case the
# pinned plugin is downloaded directly, checked, and installed by path.
#
# Usage: scripts/packer-init.sh   (run from any directory)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../packer"

version=1.1.8
sha256=dbdec022f362c9c0c351c860deb1a52a135fdfa71e126048ba45030e12714904

if packer init .; then exit 0; fi
if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
  echo "packer init failed, and the pinned plugin is for Linux x86_64 only" >&2
  exit 1
fi
echo "packer init failed: installing the qemu plugin $version by path" >&2
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
zip="packer-plugin-qemu_${version}_linux_amd64.zip"
curl -fsSL --retry 5 --retry-all-errors -o "$tmp/$zip" \
  "https://releases.hashicorp.com/packer-plugin-qemu/$version/$zip"
echo "$sha256  $tmp/$zip" | sha256sum -c --quiet -
python3 -I -m zipfile -e "$tmp/$zip" "$tmp/plugin"
bin="$(find "$tmp/plugin" -name 'packer-plugin-qemu_v*' -type f)"
chmod +x "$bin"
packer plugins install --path "$bin" github.com/hashicorp/qemu
packer init .
