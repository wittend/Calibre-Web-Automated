NAS-backed library (NFS)
========================

The container happily keeps its bulk files on a NAS while the fragile part —
the Calibre ``metadata.db`` SQLite database — stays on local storage. This is
the recommended layout when the Proxmox host has no spare space for the book
collection.

Layout
------

============================= ============================================
Path (inside the container)   Contents
============================= ============================================
``/calibre-library``          ``metadata.db`` only — keep this local
``/mnt/calibre-library``      book files, an NFS share on the NAS
``/mnt/ebook-inbox``          drop folder, a second NFS share on the NAS
``/config/processed_books``   archive of processed copies, a third share
============================= ============================================

Copy any book file into the inbox share from any machine; the ingest service
imports it into the library on the NAS share. The inbox empties as the library
fills — processed files are archived under ``/config/processed_books/``,
which is a third NAS share in this layout: left on the container disk it
grows with every import until the rootfs quota is full and the container
refuses to start.

NAS side
--------

Create three NFS shares (e.g. ``calibre-library``, ``ebook-inbox`` and
``cwa-processed``) and export them to the Proxmox host with read/write
access. On the export
options, disable root squashing (UGOS calls this "No Mapping"; ``no_root_squash``
in ``/etc/exports`` elsewhere) — it keeps one recovery path open for the host's
root user. AUTH_SYS (plain uid-based) security is the only kind that applies
here; no special NAS user is needed.

Host side
---------

Mount on the Proxmox host (not inside the container) with boot-safe options,
then pass the mounts into the container::

    mkdir -p /mnt/calibre-library /mnt/ebook-inbox /mnt/cwa-processed
    cat >> /etc/fstab <<EOF
    nas.example.lan:/volume2/calibre-library /mnt/calibre-library nfs defaults,_netdev,x-systemd.automount,nofail 0 0
    nas.example.lan:/volume2/ebook-inbox /mnt/ebook-inbox nfs defaults,_netdev,x-systemd.automount,nofail 0 0
    nas.example.lan:/volume2/cwa-processed /mnt/cwa-processed nfs defaults,_netdev,x-systemd.automount,nofail 0 0
    EOF
    systemctl daemon-reload
    mount /mnt/calibre-library && mount /mnt/ebook-inbox && mount /mnt/cwa-processed
    chmod 777 /mnt/calibre-library /mnt/ebook-inbox /mnt/cwa-processed

    pct exec <CTID> -- mkdir -p /mnt/calibre-library /mnt/ebook-inbox
    pct set <CTID> -mp0 /mnt/calibre-library,mp=/mnt/calibre-library
    pct set <CTID> -mp1 /mnt/ebook-inbox,mp=/mnt/ebook-inbox
    pct set <CTID> -mp2 /mnt/cwa-processed,mp=/config/processed_books
    pct stop <CTID> && pct start <CTID>

Move any existing ``/config/processed_books`` content onto the new share
before the first ``pct start`` — the bind mount hides whatever is still in
the container directory.

``_netdev,x-systemd.automount,nofail`` matter: a boot where the NAS is not yet
reachable must not hang the host or leave the container bound to an empty
directory. The ``chmod`` is needed because several NAS appliances create share
roots mode ``000`` and the container writes as an unmapped uid.

Container side
--------------

1. **Admin → Edit Configuration** (the page titled "Location of Calibre
   Database"): tick **Separate Book Files from Library** and set the path to
   ``/mnt/calibre-library``. ``metadata.db`` stays local; book files go to the
   NAS.
2. The ingest folder is not editable in the UI (upstream expects a Docker bind
   mount for it); edit ``dirs.json`` instead::

    pct exec <CTID> -- sed -i 's|"ingest_folder": *"[^"]*"|"ingest_folder": "/mnt/ebook-inbox"|' /opt/calibre-web-automated/dirs.json
    pct exec <CTID> -- systemctl restart calibre-web-automated cwa-ingest-service

Gotchas
-------

- **inotify does not cross NFS.** A watcher on the ingest folder never sees
  files copied through SMB (the events happen on the NAS). The units therefore
  run the ingest service with ``CWA_WATCH_MODE=poll`` (upstream's polling
  watcher), and the web service gets the venv first on ``PATH`` so the
  in-browser *Library Refresh* button runs the processor with its real
  dependencies.
- **SMB recycle-bin folders.** Shares created by some NAS appliances (UGOS and
  others) contain a hidden ``#recycle`` directory that the ingest processor
  cannot read and crashes on. Either disable the recycle bin for these two
  shares or make the folder traversable: ``chmod 777 "/mnt/ebook-inbox/#recycle"``.
- **``chown: Operation not permitted`` log lines** after each import are
  cosmetic: CWA tries to take ownership of the library folder, which NFS
  refuses. Imports succeed regardless.
- **PDFs are converted to EPUB** by default (Calibre's PDF→EPUB quality varies).
  Adjust the target/ignored formats under **Admin → CWA Settings** if you want
  PDFs kept as-is.
- Files created on the NAS carry the container's internal uid rather than a
  friendly one; harmless while the share stays 777, but visible if you browse
  the raw export from the NAS itself.
- **A full rootfs quota stops the container silently.** ``pct start`` then
  fails in the LXC pre-start hook with ``Disk quota exceeded`` — usually
  ``/config/processed_books`` is what filled it. The third share above keeps
  the archive off the container disk; the three auto-backup toggles under
  **Admin → CWA Settings** (import, conversion, Kindle EPUB fixer) decide
  whether copies are kept at all — there is no automatic deletion of
  ``processed_books`` in CWA 4.0.8.
