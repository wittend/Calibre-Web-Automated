Installation
============

Requirements
------------

- A Proxmox VE host (or Incus server) with a Debian 13 LXC template available
  (the script downloads it if missing).
- Root shell on the host.
- About 15 minutes of install time: the container downloads the Calibre
  bundle (~200 MB) and the Python dependency set.

One-line install
----------------

From the DevScripts testing repository, run as root on the host::

    curl -fsSL https://raw.githubusercontent.com/community-scripts/core/main/tools/run.sh | bash -s -- https://raw.githubusercontent.com/community-scripts/DevScripts/main ct/calibre-web-automated.sh

From the development fork::

    curl -fsSL https://raw.githubusercontent.com/community-scripts/core/main/tools/run.sh | bash -s -- https://raw.githubusercontent.com/wittend/Calibre-Web-Automated/main ct/calibre-web-automated.sh

The script asks for CPU, RAM and disk (defaults 2 vCPU / 4 GB / 16 GB), creates
the container and installs everything inside it. When it finishes it prints the
access URL, ``http://<IP>:8083``.

What gets installed
-------------------

============================= ============================================
Component                     Source
============================= ============================================
Calibre-Web Automated         latest GitHub release (source tarball)
Python runtime                CPython 3.13 via ``uv``, venv at
                              ``/opt/calibre-web-automated/.venv``
Calibre                       latest official bundle from
                              ``download.calibre-ebook.com``
kepubify                      latest GitHub release binary
System packages               ImageMagick, Ghostscript, inotify-tools,
                              SQLite, unar, gettext and the X libraries
                              Calibre needs
============================= ============================================

First login
-----------

Open ``http://<IP>:8083`` and log in with ``admin`` / ``admin123``.
Change the password immediately (Admin → Users), then follow the
`CWA quick start guide <https://github.com/crocodilestick/Calibre-Web-Automated#post-install-tasks>`_.
