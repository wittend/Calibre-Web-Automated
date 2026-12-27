# Calibre-Web Automated — Proxmox VE / Incus LXC Installer

> **Status: under development.** These scripts target the
> [community-scripts DevScripts](https://github.com/community-scripts/DevScripts)
> testing repository. Do not use in production until the script is promoted to
> [ProxmoxVE](https://github.com/community-scripts/ProxmoxVE).

Installs [Calibre-Web Automated (CWA)](https://github.com/crocodilestick/Calibre-Web-Automated)
as a fully automated eBook library on a single LXC container — bare-metal, no
Docker — with the complete automation stack (ingest watcher, auto-library,
metadata enforcement, daily backup zipper, KOReader sync, web watchdog) running
as native systemd services.

## Is it suitable for an LXC? (evaluation)

Assessed against the [community-scripts documentation](https://community-scripts.org/docs)
and the upstream repository (Dockerfile, docker-compose.yml, service scripts):

| Check | Result |
| --- | --- |
| Eligibility | ✅ 6,800+ stars, active since June 2024, GPL-3.0, tagged releases |
| Bare-metal install | ✅ CWA is a Python 3.10+ (Flask) app; the Dockerfile's install sequence (apt packages, Calibre official txz, kepubify binary, `uv`/pip requirements) translates directly to a Debian 13 LXC |
| Docker-only? | ❌ No — Docker is upstream's *packaging*, not a runtime requirement. The s6-overlay service definitions port cleanly to systemd units |
| Dependencies | Calibre (official installer), kepubify, ImageMagick, Ghostscript, inotify-tools, SQLite — all available on Debian 13 |
| Architectures | ✅ amd64 and arm64 (Calibre publishes both txz assets, kepubify both binaries, the app is pure Python) |
| Unprivileged LXC | ✅ no special syscalls needed; inotify works on local filesystems |
| Updateable | ✅ `update_script()` via `check_for_gh_release`; OS packages via `update-lxcs` |

Two deviations from the usual community-scripts pattern were unavoidable and are
disclosed here and in PR descriptions:

1. **An `abc` system user (uid/gid 1000) is created and the web app runs as it.**
   Upstream's own scripts hardcode `abc` (`s6-setuidgid abc`, `chown -R abc:abc`,
   `install -d -o abc`) and one of them re-execs itself through `s6-setuidgid`
   unless `abc` exists, so the user is a hard requirement of the application,
   not a discretionary service account.
2. **Three two-line compatibility shims** (`/usr/bin/with-contenv`,
   `/usr/bin/printcontenv`, `/usr/bin/s6-setuidgid`) let the *unmodified upstream
   service scripts* run under systemd instead of reimplementing ~1,500 lines of
   watcher logic in the install script. `s6-setuidgid` is implemented with
   `setpriv`; `with-contenv` injects the environment the s6 services expect
   (`PATH` with the venv, `CALIBRE_DBPATH`, `HOME`).

The install keeps upstream's container paths (`/config`, `/calibre-library`,
`/cwa-book-ingest`) as real directories — exactly what Docker would bind-mount
— so every hardcoded path in the upstream scripts resolves natively; only the
application code lives under `/opt` (symlinked to `/app/calibre-web-automated`).

One dependency fix is applied on top of the upstream requirements set:
`pyopenssl==24.2.1` is installed explicitly, because PyDrive2 caps pyOpenSSL
at 24.2.1 while an unconstrained resolve pairs an ancient pyOpenSSL with
cryptography 44 and the web app then crashes at import.

## One-line install

Create and install the container in one command, run as **root on the Proxmox VE
host** (or use `sudo`).

From the DevScripts testing repository:

```bash
curl -fsSL https://raw.githubusercontent.com/community-scripts/core/main/tools/run.sh | bash -s -- https://raw.githubusercontent.com/community-scripts/DevScripts/main ct/calibre-web-automated.sh
```

From this repository (development fork):

```bash
curl -fsSL https://raw.githubusercontent.com/community-scripts/core/main/tools/run.sh | bash -s -- https://raw.githubusercontent.com/wittend/Calibre-Web-Automated/main ct/calibre-web-automated.sh
```

After promotion to ProxmoxVE the standard command will be:

```bash
bash -c "$(curl -fsSSL https://community-scripts.github.io/ProxmoxVE/scripts?id=calibre-web-automated)"
```

The container is created with DHCP by default. For a fixed address — what a
shared service needs, since a moved DHCP lease takes the site away from its
clients — export the network variables before the installer runs (the
interactive installer asks the same question in advanced mode):

```bash
export var_net="192.168.1.50/24" var_gateway="192.168.1.1"
curl -fsSL https://raw.githubusercontent.com/community-scripts/core/main/tools/run.sh | bash -s -- https://raw.githubusercontent.com/community-scripts/DevScripts/main ct/calibre-web-automated.sh
```

## Resources and defaults

| | |
| --- | --- |
| Default resources | 2 vCPU · 4 GB RAM · 16 GB disk (the library grows; size the disk for your collection) |
| OS | Debian 13 (trixie), unprivileged LXC |
| Web UI | `http://<IP>:8083` |
| Default login | `admin` / `admin123` — **change it immediately** |
| OPDS | `http://<IP>:8083/opds` |
| Ingest folder | `/cwa-book-ingest` |
| Calibre library | `/calibre-library` |
| App config/data | `/config` (app.db, cwa.db, logs, processed books) |
| App code | `/opt/calibre-web-automated` (symlinked to `/app/calibre-web-automated`) |
| Config file | `/opt/calibre-web-automated/dirs.json` |

**Disk growth:** CWA archives a copy of every processed book under
`/config/processed_books/`. On the default 16 GB disk that fills the
container within a few hundred books — and a full quota makes the container
refuse to start. The copies are written by the three auto-backup toggles
under **Admin → CWA Settings** (import, conversion, Kindle EPUB fixer) —
deactivate them to stop the archive growing, or move the folder to network
storage as described in [NAS-backed library](docs/nas-library.rst).

## Services

The container runs eight systemd units, ported one-to-one from upstream's
s6-overlay definitions: `cwa-init` (boot initialisation),
`calibre-web-automated` (web UI), `cwa-ingest-service` (watcher that imports
books dropped into the ingest folder), `metadata-change-detector` (cover
enforcement), `cwa-auto-zipper` (daily backup compression), `cwa-auto-library`
(library auto-detect at boot), `cwa-process-recovery` (stale-process cleanup at
boot) and `cwa-checksum-backfill` (KOReader checksums). Upstream's
web-watchdog service exists only on the development branch and is not part of
any release, so it is not installed; systemd's `Restart=always` covers process
crashes. Check the units with
`systemctl status "cwa*"` or `journalctl -u cwa-ingest-service`.

## Updating

- **Application:** run `update` inside the container (the standard
  community-scripts updater), or use the `update-apps` host tool. The update
  stops the services, deploys the latest GitHub release, rebuilds the Python
  environment and restarts.
- **Operating system:** the container is a standard Debian 13 system, so
  [`update-lxcs`](https://community-scripts.org/docs/tools/pve/update-lxcs)
  and `update-lxcs-cron` patch it like any other community-scripts container.
- Calibre and kepubify are installed at their latest upstream versions and are
  not touched by application updates; refresh them manually if a CWA release
  requires a newer Calibre.

## NAS-backed library (optional)

The book files and the ingest drop folder can live on an NFS share while
`metadata.db` stays local — the recommended layout when the host has no spare
space. See [docs/nas-library.rst](docs/nas-library.rst) for the full recipe
(host mounts, container mount points, CWA settings, and the NAS gotchas found
in testing).

## Repository layout

```
ct/calibre-web-automated.sh          container creation + update_script()
install/calibre-web-automated-install.sh   in-container installation
json/calibre-web-automated.json      community-scripts metadata
docs/                                ReadTheDocs sources (Sphinx + Furo)
CHANGES.md                           release history
CONTRIBUTORS.md                      credits
requirements.md                      original work order
```

Build the docs locally with:

```bash
pip install -r docs/requirements.txt
sphinx-build docs/ docs/_build/html
```

## Credits

See [CONTRIBUTORS.md](CONTRIBUTORS.md). The installation sequence follows
upstream's own Dockerfile and service scripts; the scripts themselves follow
the [community-scripts](https://community-scripts.org) template and helper
library.

## License

The scripts and documentation in this repository are licensed under the
[MIT License](LICENSE). Calibre-Web Automated itself is
[GPL-3.0](https://www.gnu.org/licenses/gpl-3.0.html) and remains the work of
its contributors.

## Submission path

Local Gitea → [github.com/wittend](https://github.com/wittend) → pull request
to [community-scripts/DevScripts](https://github.com/community-scripts/DevScripts)
(with a testing issue, then `var_testurl` set) → promotion to ProxmoxVE after
review.
