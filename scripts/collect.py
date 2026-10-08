#!/usr/bin/env python3
"""Fetch the latest release of each app from GitLab.

Writes the Linux packages to work/pool/ and, for install.sh, one
public/latest/<app>.txt per app:

    version v0.1.0
    linux_amd64 <url> <sha256>
    ...
"""

import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

APPS = ["amtui", "cnc", "watui"]
API = "https://gitlab.com/api/v4/projects/"
PKG_EXT = (".deb", ".rpm", ".apk")


def get(url):
    with urllib.request.urlopen(url, timeout=60) as r:
        return r.read()


def latest_release(app):
    pid = urllib.parse.quote(f"koushamad/{app}", safe="")
    try:
        return json.loads(get(f"{API}{pid}/releases/permalink/latest"))
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None  # no release yet
        raise


def main():
    os.makedirs("work/pool", exist_ok=True)
    os.makedirs("public/latest", exist_ok=True)
    found = 0
    for app in APPS:
        rel = latest_release(app)
        if not rel:
            print(f"{app}: no release yet, skipped")
            continue
        links = {l["name"]: l["direct_asset_url"] or l["url"] for l in rel["assets"]["links"]}
        sums = {}
        if "checksums.txt" in links:
            for line in get(links["checksums.txt"]).decode().splitlines():
                digest, name = line.split()
                sums[name] = digest
        lines = [f"version {rel['tag_name']}"]
        for name, url in sorted(links.items()):
            if name.endswith(PKG_EXT):
                data = get(url)
                with open(f"work/pool/{name}", "wb") as f:
                    f.write(data)
                found += 1
            elif name.endswith(".tar.gz"):
                # amtui_0.1.0_linux_amd64.tar.gz -> linux_amd64
                platform = "_".join(name[: -len(".tar.gz")].split("_")[-2:])
                lines.append(f"{platform} {url} {sums.get(name, '-')}")
        with open(f"public/latest/{app}.txt", "w") as f:
            f.write("\n".join(lines) + "\n")
        print(f"{app}: {rel['tag_name']}, {len(lines) - 1} archives")
    print(f"{found} packages collected")
    if found == 0:
        print("nothing to publish yet", file=sys.stderr)


if __name__ == "__main__":
    main()
