Usage
=====

Adding books
------------

Drop files into ``/cwa-book-ingest`` (SMB/NFS share, ``scp``, the web
upload — anything that writes there). The ingest service picks them up, imports
them into the Calibre library at ``/calibre-library``, converts them to
your target format and files the originals under
``/config/processed_books/``. The behaviour (target format, ignored
formats, auto-convert rules) is configured in the **CWA Settings** page of the
web UI.

Paths inside the container
--------------------------

=============================== =====================================
Path                            Contents
=============================== =====================================
``/opt/calibre-web-automated``  application code (symlinked to
                                ``/app/calibre-web-automated``)
``/config``                     app.db, cwa.db, logs, processed books,
                                Calibre config
``/calibre-library``            the Calibre library
``/cwa-book-ingest``            the ingest folder
=============================== =====================================

These match the upstream Docker image's bind-mount points exactly.

Services
--------

All automation runs as systemd units. Inside the container:

.. code-block:: bash

    systemctl status "cwa*" calibre-web-automated
    journalctl -u cwa-ingest-service -f

============================ ==================================================
Unit                         Role
============================ ==================================================
``cwa-init``                 boot initialisation (databases, permissions)
``calibre-web-automated``    web UI and OPDS on port 8083
``cwa-ingest-service``       watches the ingest folder and imports books
``metadata-change-detector`` applies cover/metadata enforcement rules
``cwa-auto-zipper``          compresses the day's backups near midnight
``cwa-auto-library``         finds/creates the Calibre library at boot
``cwa-process-recovery``     clears stale locks and temp files at boot
``cwa-checksum-backfill``    fills KOReader sync checksums
============================ ==================================================

Optional configuration
----------------------

Environment variables understood by the services (add them with
``systemctl edit`` drop-ins, e.g. ``systemctl edit calibre-web-automated``):

- ``CWA_PORT_OVERRIDE`` — change the web port (default 8083).
- ``HARDCOVER_TOKEN`` — Hardcover metadata provider API key (can also be set
  in the web UI).
- ``NETWORK_SHARE_MODE=true`` — polling watchers instead of inotify, for
  libraries on NFS/SMB mounts.
- ``CWA_WATCH_MODE=poll`` — force polling for the ingest and metadata watchers.
