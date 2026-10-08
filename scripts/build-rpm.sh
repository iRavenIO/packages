#!/bin/sh
# rpm repository in public/rpm with signed metadata (runs in fedora).
# The packages themselves are signed by each app's release pipeline.
set -eu
ls work/pool/*.rpm >/dev/null 2>&1 || { echo "no .rpm packages released yet"; exit 0; }
: "${GPG_KEY_FILE:?the signing key is not set up yet (see README)}"
dnf -y -q install createrepo_c gnupg2 >/dev/null

mkdir -p public/rpm
cp work/pool/*.rpm public/rpm/
createrepo_c --quiet public/rpm

export GNUPGHOME="$(mktemp -d)"
gpg --batch --quiet --import "$GPG_KEY_FILE"
gpg --batch --yes --armor --detach-sign -o public/rpm/repodata/repomd.xml.asc public/rpm/repodata/repomd.xml
echo "rpm: $(ls public/rpm/*.rpm | wc -l) packages"
