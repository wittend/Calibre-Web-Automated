# Gotchas log — personal use

Running notes from real-world use of this container (CTID 121 on foxbat,
NFS-backed library on UGNAS-01). Entries feed the eventual community-scripts
PR description and docs. Newest first.

Format: `YYYY-MM-DD — symptom → cause → fix/workaround — [fixed in script? y/n]`

## Log

- 2026-12-27 — Client could not reach the site → two stacked causes: the CT
  was the only one on DHCP and its lease had moved, and the container was
  down because the 16G rootfs quota was 100% full (`pct start` died in the
  LXC pre-start hook with "Disk quota exceeded") — `/config/processed_books`
  had grown to 15G → static IP 10.0.0.102/23 (reserved on the router by
  hand), `processed_books` moved to a third NAS share (mp2). CWA 4.0.8 has
  no auto-delete for the archive — the three auto-backup toggles in CWA
  Settings (import/conversion/epub-fixer) are what write it — **n** (runtime
  configuration; README, JSON notes and nas-library.rst updated)

- 2026-12-24 — Ingest queue stalls silently after a while; refresh button
  popup "unexpected error" → two bugs: inotify never fires for files copied
  over SMB to an NFS mount (watcher sleeps forever), and the web service's
  refresh subprocess used system python3 without the app deps
  (`No module named 'tabulate'`) → ingest unit switched to
  `CWA_WATCH_MODE=poll`, web unit gets venv first on PATH — **y** (commit
  d34c92a)

- 2026-12-23 — Library Refresh popup "unexpected error" right after NAS
  setup → ingest processor crashes on the NAS share's hidden `#recycle`
  directory (unreadable) → `chmod 777 "/mnt/ebook-inbox/#recycle"`; upstream
  should skip unreadable dirs — **n** (upstream bug, worth reporting)

- 2026-12-23 — `chown: Operation not permitted` lines after every import →
  CWA tries to chown the NFS library folder, NFS refuses → cosmetic,
  imports succeed; ignore — **n** (by design)

- 2026-12-23 — Fresh install showed CWA "Troubleshooting your DB" page after
  login → web service started before cwa-auto-library created metadata.db,
  and SQLAlchemy created a bogus empty 4 KB database → unit ordering fixed
  (web now Requires cwa-auto-library); repair of the bad db was one-time —
  **y** (commit 5ed3156)

- 2026-12-23 — Ingest "ingested" the application's own html/txt files,
  destroying cps/templates → shipped dirs.json is compact JSON, upstream's
  grep needs a space after the colon, empty watch folder made the fallback
  poller scan the filesystem → scripts rewrite dirs.json after every deploy
  + ingest WorkingDirectory pinned — **y** (commit b9aef7e)

- 2026-12-23 — Install failed: "Unsupported archive type: HTML document" →
  Calibre tarball is `calibre-<ver>-x86_64.txz`, not `amd64` →
  `arch_resolve "x86_64" "arm64"` — **y** (commit 1f260f0)

## Watch list (not yet triggered, expected candidates)

- PDF→EPUB conversion quality on the PDF collection
- Behavior after an application `update` (CLEAN_INSTALL path with the NAS
  library mounted)
- NAS reboot / NFS outage recovery (automount reconnection)
- Whether the NAS share keeps up with the processed_books archive now that
  the auto-backup toggles are still on (revisit if the share grows large)
- Filename edge cases: very long names, unicode, `(1)` duplicates
