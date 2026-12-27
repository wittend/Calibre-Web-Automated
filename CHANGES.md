# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Documentation site precursors under `docs/` (Sphinx + Furo) and `.readthedocs.yaml`.
- `docs/nas-library.rst`: NFS-backed library recipe (book files and ingest
  folder on a NAS share, `metadata.db` local), verified on live hardware.
- Ingest unit runs with `CWA_WATCH_MODE=poll` (inotify events do not cross
  NFS, so a watcher on a NAS-backed ingest folder would sleep forever), and
  the web unit puts the venv first on `PATH` so the in-browser library
  refresh subprocess finds the application dependencies.
- `tools/` helper scripts used during hardware testing (diagnostics and
  one-time repairs); not part of the community-scripts submission.
- Static-IP install guidance (`var_net`/`var_gateway` in the README) and
  processed-books disk-growth guidance (README, JSON notes, NAS recipe): CWA
  archives every processed book under `/config/processed_books/`, and a full
  rootfs quota makes the container fail to start with only a
  "Disk quota exceeded" line from the LXC pre-start hook.

## [0.1.0] - 2026-12-22

### Added
- `ct/calibre-web-automated.sh`: Proxmox VE / Incus LXC container script for
  Calibre-Web Automated with a working `update_script()` based on
  `check_for_gh_release`.
- `install/calibre-web-automated-install.sh`: bare-metal installation inside the
  container: Python 3.13 via `uv` (managed interpreter under `/opt/uv-python`
  so the `abc` user can execute it), upstream Calibre (official txz installer),
  kepubify, and eight systemd units ported from the upstream s6-overlay
  service definitions (`cwa-init`, web, ingest, metadata-change-detector,
  auto-zipper, auto-library, process-recovery, checksum-backfill). The
  upstream web-watchdog exists only on the development branch, not in any
  release, and is not installed.
- `json/calibre-web-automated.json`: community-scripts metadata (resources,
  port 8083, default credentials, notes).
- Compatibility shims `/usr/bin/with-contenv`, `/usr/bin/printcontenv` and
  `/usr/bin/s6-setuidgid` so the upstream service scripts run unmodified under
  systemd, and an `abc` system user (uid/gid 1000) as the upstream scripts
  hardcode it.
- Explicit `pyopenssl==24.2.1` pin after the requirements install (PyDrive2's
  cap plus an unconstrained resolver otherwise produce a pyOpenSSL/cryptography
  pair that crashes the web app at startup).
- The release tarball's `dirs.json` uses a compact JSON format that upstream's
  ingest service `grep` cannot parse; an empty watch folder then makes its
  fallback poller scan the filesystem and "ingest" the application's own
  files. The scripts rewrite `dirs.json` with standard spacing after every
  deploy, and the ingest unit pins `WorkingDirectory=/cwa-book-ingest` as a
  containment measure.
- README, LICENSE (MIT for the scripts, GPL-3.0 notice for the application),
  CHANGES.md and CONTRIBUTORS.md.

[Unreleased]: https://github.com/wittend/Calibre-Web-Automated/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/wittend/Calibre-Web-Automated/releases/tag/v0.1.0
