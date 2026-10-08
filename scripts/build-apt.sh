#!/bin/sh
# Signed apt repository in public/deb (runs in debian:stable-slim).
set -eu
ls work/pool/*.deb >/dev/null 2>&1 || { echo "no .deb packages released yet"; exit 0; }
: "${GPG_KEY_FILE:?the signing key is not set up yet (see README)}"
apt-get update -qq
apt-get install -y -qq --no-install-recommends apt-utils gnupg >/dev/null

mkdir -p public/deb/pool
cp work/pool/*.deb public/deb/pool/
cd public/deb
for arch in amd64 arm64; do
	dir=dists/stable/main/binary-$arch
	mkdir -p "$dir"
	apt-ftparchive --arch "$arch" packages pool >"$dir/Packages"
	gzip -9kf "$dir/Packages"
done
apt-ftparchive \
	-o APT::FTPArchive::Release::Origin=koushamad \
	-o APT::FTPArchive::Release::Label=koushamad \
	-o APT::FTPArchive::Release::Suite=stable \
	-o APT::FTPArchive::Release::Codename=stable \
	-o APT::FTPArchive::Release::Architectures="amd64 arm64" \
	-o APT::FTPArchive::Release::Components=main \
	release dists/stable >dists/stable/Release

export GNUPGHOME="$(mktemp -d)"
gpg --batch --quiet --import "$GPG_KEY_FILE"
gpg --batch --yes --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release
gpg --batch --yes --clearsign -o dists/stable/InRelease dists/stable/Release
echo "apt: $(ls pool | wc -l) packages"
