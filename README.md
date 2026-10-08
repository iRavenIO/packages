# koushamad/packages

The package site for amtui, cnc and watui:
https://koushamad.gitlab.io/packages

It holds the signed apt (Debian, Ubuntu), rpm (Fedora, RHEL, openSUSE) and
Alpine repositories, `install.sh` for any Mac or Linux, and the public signing
keys. Homebrew lives in
[koushamad/homebrew-tap](https://gitlab.com/koushamad/homebrew-tap) and Arch in
the AUR (`amtui-bin`, `cnc-bin`, `watui-bin`).

## How it is built

Nothing here is edited by hand. When an app is tagged `v*`, its pipeline
publishes the release and then triggers this project's pipeline, which:

1. `collect`: downloads the latest release of every app from GitLab;
2. `apt`, `rpm`, `apk`: builds the repositories and signs their metadata;
3. `pages`: publishes them with `site/` and `keys/`;
4. `verify`: installs the apps from the live site in clean Debian, Ubuntu,
   Fedora, openSUSE, Alpine and Arch containers and checks `--version`.

Only the latest version of each app is in the repositories; every version
stays downloadable from the app's GitLab Releases page.

## Keys

| CI variable | Type | What it is |
|---|---|---|
| `GPG_KEY_FILE` | file, protected, masked | GPG key that signs the apt Release files, the rpm metadata and (in each app) the rpm packages |
| `APK_KEY_FILE` | file, protected, masked | RSA key that signs the Alpine index and packages |

The private keys are kept in Vault under `kv/platform/packaging`; only the
public halves are in `keys/`. Without the keys the site still publishes
`install.sh`, and the signed repositories are skipped.

## License

MIT, see [LICENSE](LICENSE).
