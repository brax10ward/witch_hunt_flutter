#!/bin/sh
# Installs the Flutter version in .flutter-version on a Linux build machine,
# after checking it against the checksum Google publishes.
# Usage: tool/install_flutter.sh <folder>
set -eu
cd "$(dirname "$0")/.."

version=$(cat .flutter-version)
target=$1
releases=https://storage.googleapis.com/flutter_infra_release/releases

checksum=$(curl -fsSL "$releases/releases_linux.json" | jq -er --arg v "$version" \
  'first(.releases[] | select(.version == $v and .channel == "stable")) | .sha256')

mkdir -p "$target"
archive=$(mktemp)
curl -fsSL -o "$archive" \
  "$releases/stable/linux/flutter_linux_$version-stable.tar.xz"
echo "$checksum  $archive" | sha256sum -c -
tar -xJf "$archive" -C "$target" --strip-components=1
rm "$archive"
