#!/bin/sh
# Signed Alpine repository in public/apk/<arch> (runs in alpine).
set -eu
ls work/pool/*.apk >/dev/null 2>&1 || { echo "no .apk packages released yet"; exit 0; }
: "${APK_KEY_FILE:?the signing key is not set up yet (see README)}"
apk add -q abuild

# apk index checks the package signatures against the public key.
cp keys/koushamad-packages.rsa.pub /etc/apk/keys/
for arch in x86_64 aarch64; do
	dir=public/apk/$arch
	mkdir -p "$dir"
	# apk fetches <name>-<version>.apk; releases call them <name>_<version>_<arch>.apk.
	for f in work/pool/*_"$arch".apk; do
		base=$(basename "$f" "_$arch.apk")
		cp "$f" "$dir/${base%%_*}-${base#*_}.apk"
	done
	(cd "$dir" && apk index --quiet -o APKINDEX.tar.gz -- *.apk)
	cp "$APK_KEY_FILE" /tmp/koushamad-packages.rsa
	abuild-sign -q -k /tmp/koushamad-packages.rsa -p koushamad-packages.rsa.pub "$dir/APKINDEX.tar.gz"
	rm /tmp/koushamad-packages.rsa
done
echo "apk: $(ls public/apk/*/*.apk | wc -l) packages"
