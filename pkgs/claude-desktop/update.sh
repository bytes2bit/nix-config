#!/usr/bin/env bash
# Pin package.nix to the newest Claude Desktop in Anthropic's APT repository.
# Trust chain: pinned signing-key fingerprint -> signed InRelease -> Packages
# index checksum -> .deb SHA-256, which becomes the Nix hash.
# Run with `make update-claude`.
set -euo pipefail

repo=https://downloads.claude.ai/claude-desktop
# Published at https://code.claude.com/docs/en/desktop-linux
fingerprint=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
pkgfile="$(dirname "$0")/package.nix"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GNUPGHOME="$tmp/gnupg"
mkdir -m 700 "$GNUPGHOME"

curl -fsSL "$repo/key.asc" -o "$tmp/key.asc"
gpg --batch --quiet --import "$tmp/key.asc"
if ! gpg --batch --with-colons --list-keys | grep -q "^fpr:::::::::$fingerprint:"; then
  echo "Signing key fingerprint does not match $fingerprint" >&2
  exit 1
fi

curl -fsSL "$repo/apt/stable/dists/stable/InRelease" -o "$tmp/InRelease"
gpg --batch --quiet --output "$tmp/Release" --decrypt "$tmp/InRelease"

curl -fsSL "$repo/apt/stable/dists/stable/main/binary-amd64/Packages" -o "$tmp/Packages"
expected=$(awk '/^SHA256:/{s=1;next} /^[^ ]/{s=0} s && $3=="main/binary-amd64/Packages"{print $1}' "$tmp/Release")
actual=$(sha256sum "$tmp/Packages" | cut -d' ' -f1)
if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
  echo "Packages index checksum mismatch" >&2
  exit 1
fi

read -r version sha256 < <(
  awk '/^Version:/{v=$2} /^SHA256:/{print v, $2}' "$tmp/Packages" | sort -V | tail -n1
)
hash=$(nix hash convert --hash-algo sha256 --to sri "$sha256")

current=$(sed -n 's/^  version = "\(.*\)";/\1/p' "$pkgfile")
if [ "$current" = "$version" ]; then
  echo "claude-desktop is already at $version"
  exit 0
fi

sed -i \
  -e "s|^  version = \".*\";|  version = \"$version\";|" \
  -e "s|hash = \"sha256-.*\";|hash = \"$hash\";|" \
  "$pkgfile"
echo "claude-desktop: $current -> $version"
