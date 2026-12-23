Updating
========

Application updates
-------------------

The container implements the standard community-scripts update mechanism:

- Inside the container, run ``update``.
- From the Proxmox VE host, the ``update-apps`` tool updates every tagged
  community-scripts container, this one included.

The update stops the services, deploys the newest
`GitHub release <https://github.com/crocodilestick/Calibre-Web-Automated/releases>`_,
keeps ``dirs.json`` and the runtime working directories, rebuilds the Python
virtual environment from the new release's ``requirements.txt``, recompiles
translations and the KOReader plugin package, then restarts everything. Your
databases, library and ingest folder are never touched.

Operating-system updates
------------------------

The container is a plain Debian 13 system, so the host tools
`update-lxcs <https://community-scripts.org/docs/tools/pve/update-lxcs>`_ and
its cron variant patch its OS packages like any other community-scripts
container.

Calibre and kepubify
--------------------

Both are installed at their latest upstream version at install time and are
left alone by application updates. If a CWA release requires a newer Calibre,
install it inside the container with the official one-liner from
`calibre-ebook.com <https://calibre-ebook.com/download_linux>`_.
