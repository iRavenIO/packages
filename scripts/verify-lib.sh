# Sourced by the verify jobs: install every released app from the live
# site, the way the README tells people to, and run it.

# The apps that have a release (collect wrote public/latest/<app>.txt).
APPS=$(for f in public/latest/*.txt; do if [ -e "$f" ]; then basename "$f" .txt; fi; done)

# Before the first release there is nothing to install.
nothing_yet() {
	[ -z "$APPS" ] || return 1
	echo "no app has a release yet; nothing to verify"
}

check_versions() {
	for app in $APPS; do
		want=$(awk '$1 == "version" {print $2}' "public/latest/$app.txt")
		got=$("$app" --version)
		echo "$got"
		[ "$got" = "$app $want" ] || { echo "expected $app $want"; exit 1; }
	done
}

# Pages deploys a little after the pages job; wait for this pipeline's data.
wait_for_site() {
	for app in $APPS; do
		i=0
		until curl -fsSL "$BASE/latest/$app.txt" 2>/dev/null | cmp -s - "public/latest/$app.txt"; do
			i=$((i + 1))
			[ $i -lt 60 ] || { echo "site did not update"; exit 1; }
			sleep 10
		done
	done
}

verify_apt() {
	nothing_yet && return 0
	apt-get update -qq && apt-get install -y -qq curl gpg ca-certificates >/dev/null
	wait_for_site
	install -d /etc/apt/keyrings
	curl -fsSL "$BASE/keys/koushamad.asc" | gpg --dearmor -o /etc/apt/keyrings/koushamad.gpg
	echo "deb [signed-by=/etc/apt/keyrings/koushamad.gpg] $BASE/deb stable main" >/etc/apt/sources.list.d/koushamad.list
	apt-get update -qq
	apt-get install -y -qq $APPS
	check_versions
}

verify_dnf() {
	nothing_yet && return 0
	wait_for_site
	curl -fsSL "$BASE/koushamad.repo" -o /etc/yum.repos.d/koushamad.repo
	dnf -y -q install $APPS
	check_versions
}

verify_zypper() {
	nothing_yet && return 0
	zypper -n -q install curl >/dev/null
	wait_for_site
	rpm --import "$BASE/keys/koushamad.asc"
	zypper -n ar "$BASE/koushamad.repo"
	zypper -n --gpg-auto-import-keys install $APPS
	check_versions
}

verify_apk() {
	nothing_yet && return 0
	apk add -q curl
	wait_for_site
	curl -fsSL "$BASE/keys/koushamad-packages.rsa.pub" -o /etc/apk/keys/koushamad-packages.rsa.pub
	echo "$BASE/apk" >>/etc/apk/repositories
	apk update -q
	apk add $APPS
	check_versions
}

verify_install_sh() {
	nothing_yet && return 0
	pacman -Sy --noconfirm --needed curl >/dev/null
	wait_for_site
	curl -fsSL "$BASE/install.sh" | PREFIX=/usr/local/bin sh -s $APPS
	check_versions
}
