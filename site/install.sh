#!/bin/sh
# Install amtui, cnc or watui on macOS or Linux (amd64, arm64).
#
#   curl -fsSL https://koushamad.gitlab.io/packages/install.sh | sh -s amtui
#   curl -fsSL https://koushamad.gitlab.io/packages/install.sh | sh -s amtui cnc watui
#
# The archive is checked against the release checksum before anything is
# installed. PREFIX=/some/bin picks the target folder; by default it is
# /usr/local/bin when writable, otherwise ~/.local/bin.
set -eu

BASE=${BASE:-https://koushamad.gitlab.io/packages}

die() { echo "install.sh: $*" >&2; exit 1; }

[ $# -gt 0 ] || die "name what to install: amtui, cnc or watui"

case $(uname -s) in
Linux) os=linux ;;
Darwin) os=darwin ;;
*) die "only macOS and Linux are supported" ;;
esac
case $(uname -m) in
x86_64 | amd64) arch=amd64 ;;
aarch64 | arm64) arch=arm64 ;;
*) die "only amd64 and arm64 are supported" ;;
esac

if command -v sha256sum >/dev/null 2>&1; then
	sha() { sha256sum "$1" | cut -d' ' -f1; }
else
	sha() { shasum -a 256 "$1" | cut -d' ' -f1; }
fi

if [ -n "${PREFIX:-}" ]; then
	dest=$PREFIX
elif [ -w /usr/local/bin ]; then
	dest=/usr/local/bin
else
	dest=$HOME/.local/bin
fi
mkdir -p "$dest"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

for app in "$@"; do
	case $app in
	amtui | cnc | watui) ;;
	*) die "unknown app: $app (amtui, cnc or watui)" ;;
	esac
	curl -fsSL "$BASE/latest/$app.txt" -o "$tmp/$app.txt" || die "no release of $app yet"
	# Plain shell: minimal systems (openSUSE images, for one) have no awk.
	version= url= want=
	while read -r key a b; do
		case $key in
		version) version=$a ;;
		"${os}_$arch") url=$a want=$b ;;
		esac
	done <"$tmp/$app.txt"
	[ -n "$url" ] || die "$app $version has no build for ${os}_$arch"

	echo "downloading $app $version for ${os}_$arch"
	curl -fsSL "$url" -o "$tmp/$app.tar.gz"
	[ "$(sha "$tmp/$app.tar.gz")" = "$want" ] || die "checksum mismatch for $app, nothing installed"
	tar -xzf "$tmp/$app.tar.gz" -C "$tmp" "$app"
	install -m 0755 "$tmp/$app" "$dest/$app"
	echo "installed $dest/$app ($("$dest/$app" --version))"

	case "$app/$os" in
	amtui/linux) echo "  amtui plays through Chromium with Widevine; see https://gitlab.com/koushamad/amtui#linux" ;;
	cnc/linux) echo "  to mount a cloud as a folder, install fuse3 (fusermount3)" ;;
	esac
done

case ":$PATH:" in
*":$dest:"*) ;;
*) echo "note: $dest is not on your PATH" ;;
esac
