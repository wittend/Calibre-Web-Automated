Architecture and suitability
============================

How the Docker design maps to the LXC
-------------------------------------

Upstream ships CWA as a LinuxServer.io-style Docker image: an Ubuntu base with
s6-overlay supervising nine services, everything running as the ``abc`` user
and all state in ``/config``, ``/calibre-library`` and ``/cwa-book-ingest``.
The scripts reproduce that layout on bare metal:

========================= ===============================================
Docker concept            systemd equivalent
========================= ===============================================
s6-overlay supervision    one systemd unit per service (see Usage)
``with-contenv`` env vars ``/usr/bin/with-contenv`` shim exporting
                          ``PATH`` (venv first), ``CALIBRE_DBPATH``, ``HOME``
``s6-setuidgid abc``      ``/usr/bin/s6-setuidgid`` shim built on ``setpriv``
``printcontenv``          ``/usr/bin/printcontenv`` shim (``printenv``)
bind mounts               real directories at ``/config``,
                          ``/calibre-library``, ``/cwa-book-ingest`` (kept as
                          real dirs, not symlinks, because upstream's
                          ``chown -R`` calls do not dereference a symlinked
                          final path); app code under ``/opt``, symlinked to
                          ``/app/calibre-web-automated``
``/app/CWA_RELEASE``      written from the version stamp ``~/.calibre-web-automated``
``/CALIBRE_RELEASE``      written after the Calibre installer runs
PUID/PGID=1000            ``abc`` user with uid/gid 1000; uv's managed CPython
                          is relocated to ``/opt/uv-python`` (via
                          ``UV_PYTHON_INSTALL_DIR``) so the venv interpreter is
                          executable by ``abc``, not only by root
========================= ===============================================

The upstream service scripts (``root/etc/s6-overlay/s6-rc.d/*/run`` in the
release tarball) are executed **unmodified** by the systemd units through the
shims. Reimplementing the ingest watcher (~600 lines of inotify, batching and
retry logic) in the install script would have been a guaranteed drift source.
The upstream web-watchdog service exists only on the development branch (not
in any release) and is therefore not installed; ``Restart=always`` covers
process crashes until it ships.

Why the ``abc`` user is required
--------------------------------

Several upstream scripts hardcode ``abc``: ``cwa-init`` chowns state to it,
the ingest service re-execs itself through ``s6-setuidgid abc`` unless ``abc``
exists (and loops forever if the drop cannot happen), and the web process runs
as ``abc`` so its files stay consistently owned. The user is therefore created
with uid/gid 1000 and home ``/config``, matching upstream's PUID/PGID default.

Suitability assessment summary
------------------------------

- **Eligibility**: CWA has 6,800+ stars, is actively maintained, older than six
  months and publishes tagged releases — it meets the community-scripts
  application requirements.
- **Bare-metal feasibility**: confirmed by reading the upstream Dockerfile —
  every step is an apt package, a released binary, or a pip install. Nothing
  requires Docker at runtime.
- **arm64**: Calibre publishes ``arm64`` bundles, kepubify ships
  ``kepubify-linux-arm64``, the application is pure Python.
- **Unprivileged containers**: no special privileges required; inotify works on
  local filesystems (use ``NETWORK_SHARE_MODE=true`` on network mounts).
- **Updateable**: ``update_script()`` uses ``check_for_gh_release``; OS updates
  flow through ``update-lxcs``.

Known limitations
-----------------

- PyDrive2 caps ``pyOpenSSL<=24.2.1``; the scripts install ``pyopenssl==24.2.1``
  explicitly after the requirements set, because the unconstrained resolution
  (pyOpenSSL 22 + cryptography 44) crashes the web app at import time.
- Calibre and kepubify are not refreshed by ``update`` (see Updating).
- The web UI has no HTTPS out of the box; put it behind a reverse proxy if it
  leaves the LAN.
- ``cwa-init`` logs a harmless error about ``/etc/ImageMagick-6`` on Debian 13
  (which ships ImageMagick 7; the policy is linked for version 7 by the
  install script).
