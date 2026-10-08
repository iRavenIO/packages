# Sourced by the verify jobs: install every released app from the live
# site, the way the README tells people to, and run it.

# The apps that have a release (collect wrote public/latest/<app>.txt).
APPS=$(for f in public/latest/*.txt; do if [ -e "$f" ]; then basename "$f" .txt; fi; done | tr "\n" " ")

# Before the first release there is nothing to install.
nothing_yet() {
	[ -z "$APPS" ] || return 1
	echo "no app has a release yet; nothing to verify"
}

# Expected versions come from the live site: when several releases land at
# once, a newer pipeline may already have replaced this one's data, and the
# site is what people actually install from.
check_versions() {
	for app in $APPS; do
		want=$(curl -fsSL --retry 5 --retry-all-errors "$BASE/latest/$app.txt" | sed -n 's/^version //p')
		got=$("$app" --version)
		echo "$got"
		[ "$got" = "$app $want" ] || { echo "expected $app $want"; exit 1; }
	done
}

# Pages deploys a little after the pages job. Wait until the site serves this
# pipeline's data, or move on after 5 minutes (a newer pipeline deployed).
wait_for_site() {
	i=0
	while [ $i -lt 30 ]; do
		same=1
		for app in $APPS; do
			[ "$(curl -fsSL "$BASE/latest/$app.txt" 2>/dev/null)" = "$(cat "public/latest/$app.txt")" ] || same=0
		done
		[ $same = 1 ] && return 0
		i=$((i + 1))
		sleep 10
	done
	echo "the site has moved on to a newer pipeline; checking what it serves now"
}

# The CDN can lag a moment behind a deploy; try the install up to 3 times.
retry() {
	n=1
	until "$@"; do
		[ $n -lt 3 ] || return 1
		n=$((n + 1))
		echo "retrying in 30s: $*"
		sleep 30
	done
}

verify_apt() {
	nothing_yet && return 0
	apt-get update -qq && apt-get install -y -qq curl gpg ca-certificates >/dev/null
	wait_for_site
	install -d /etc/apt/keyrings
	curl -fsSL "$BASE/keys/koushamad.asc" | gpg --dearmor -o /etc/apt/keyrings/koushamad.gpg
	echo "deb [signed-by=/etc/apt/keyrings/koushamad.gpg] $BASE/deb stable main" >/etc/apt/sources.list.d/koushamad.list
	retry sh -c "apt-get update -qq && apt-get install -y -qq $APPS"
	check_versions
}

verify_dnf() {
	nothing_yet && return 0
	wait_for_site
	curl -fsSL "$BASE/koushamad.repo" -o /etc/yum.repos.d/koushamad.repo
	retry dnf -y -q --refresh install $APPS
	check_versions
}

verify_zypper() {
	nothing_yet && return 0
	zypper -n -q install curl >/dev/null
	wait_for_site
	rpm --import "$BASE/keys/koushamad.asc"
	zypper -n ar "$BASE/koushamad.repo"
	retry zypper -n --gpg-auto-import-keys install $APPS
	check_versions
}

verify_apk() {
	nothing_yet && return 0
	apk add -q curl
	wait_for_site
	curl -fsSL "$BASE/keys/koushamad-packages.rsa.pub" -o /etc/apk/keys/koushamad-packages.rsa.pub
	echo "$BASE/apk" >>/etc/apk/repositories
	retry sh -c "apk update -q && apk add $APPS"
	check_versions
}

verify_install_sh() {
	nothing_yet && return 0
	pacman -Sy --noconfirm --needed curl >/dev/null
	wait_for_site
	retry sh -c "curl -fsSL $BASE/install.sh | PREFIX=/usr/local/bin sh -s $APPS"
	check_versions
}
