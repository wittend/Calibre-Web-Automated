#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: wittend (wittend)
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/crocodilestick/Calibre-Web-Automated

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apt install -y \
  build-essential \
  libldap2-dev \
  libsasl2-dev \
  python3-dev \
  fontconfig \
  gettext \
  ghostscript \
  imagemagick \
  inotify-tools \
  lsof \
  procps \
  sqlite3 \
  unar \
  xdg-utils \
  xz-utils \
  zip \
  libegl1 \
  libgl1 \
  libglx-mesa0 \
  libnss3 \
  libopengl0 \
  libxkbcommon0 \
  libxcomposite1 \
  libxcursor1 \
  libxdamage1 \
  libxfixes3 \
  libxkbfile1 \
  libxrandr2 \
  libxrender1 \
  libxtst6
msg_ok "Installed Dependencies"

export UV_PYTHON_INSTALL_DIR="/opt/uv-python"
PYTHON_VERSION="3.13" setup_uv

fetch_and_deploy_gh_release "calibre-web-automated" "crocodilestick/Calibre-Web-Automated" "tarball"

fetch_and_deploy_gh_release "kepubify" "pgaskin/kepubify" "singlefile" "latest" "/usr/bin" "kepubify-linux-$(arch_resolve "64bit" "arm64")"

msg_info "Installing Calibre"
curl_with_retry "https://download.calibre-ebook.com/" "/tmp/calibre-releases.html"
CALIBRE_MAJOR=$(grep -o 'href="[0-9]*\.html"' /tmp/calibre-releases.html | head -1 | tr -dc '0-9')
curl_with_retry "https://download.calibre-ebook.com/${CALIBRE_MAJOR}.html" "/tmp/calibre-${CALIBRE_MAJOR}.html"
CALIBRE_VERSION=$(grep -o 'href="[0-9]*\.[0-9]*\.[0-9]*/"' "/tmp/calibre-${CALIBRE_MAJOR}.html" | head -1 | tr -dc '0-9.')
fetch_and_deploy_from_url "https://download.calibre-ebook.com/${CALIBRE_VERSION}/calibre-${CALIBRE_VERSION}-$(arch_resolve "x86_64" "arm64").txz" "/app/calibre"
$STD /app/calibre/calibre_postinstall
echo "$CALIBRE_VERSION" >/CALIBRE_RELEASE
msg_ok "Installed Calibre ${CALIBRE_VERSION}"

msg_info "Setting Up Calibre-Web Automated"
groupadd -g 1000 abc
install -d /config /calibre-library /cwa-book-ingest
ln -sfn /opt/calibre-web-automated /app/calibre-web-automated
useradd -M -d /config -u 1000 -g abc -s /usr/sbin/nologin abc

$STD uv venv /opt/calibre-web-automated/.venv
$STD uv pip install -p /opt/calibre-web-automated/.venv/bin/python -r /opt/calibre-web-automated/requirements.txt -r /opt/calibre-web-automated/optional-requirements.txt
$STD uv pip install -p /opt/calibre-web-automated/.venv/bin/python "pyopenssl==24.2.1" # PyDrive2 caps pyOpenSSL; 24.2.1 is the newest release that works with the resolved cryptography

$STD bash /opt/calibre-web-automated/scripts/compile_translations.sh

cd /opt/calibre-web-automated/koreader/plugins
$STD zip -r koplugin.zip cwasync.koplugin/
cp koplugin.zip /opt/calibre-web-automated/cps/static/
cd /root

install -d /defaults
cp /opt/calibre-web-automated/root/defaults/policy.xml /defaults/policy.xml
if [[ -d /etc/ImageMagick-7 ]]; then
  ln -sf /defaults/policy.xml /etc/ImageMagick-7/policy.xml
fi

cat <<EOF >/usr/bin/with-contenv
#!/usr/bin/env bash
export PATH="/opt/calibre-web-automated/.venv/bin:\$PATH"
export CALIBRE_DBPATH=/config
export HOME=/config
exec "\$@"
EOF
cat <<EOF >/usr/bin/printcontenv
#!/usr/bin/env bash
printenv "\${1:-}"
EOF
cat <<EOF >/usr/bin/s6-setuidgid
#!/usr/bin/env bash
exec setpriv --reuid="\$1" --regid="\$1" --init-groups "\${@:2}"
EOF
chmod +x /usr/bin/with-contenv /usr/bin/printcontenv /usr/bin/s6-setuidgid

echo "$(cat ~/.calibre-web-automated)" >/app/CWA_RELEASE
chmod +x /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/*/run
chmod 775 /opt/calibre-web-automated/cps/editbooks.py /opt/calibre-web-automated/cps/admin.py
chown -R abc:abc /config /calibre-library /cwa-book-ingest /opt/calibre-web-automated
chown abc:abc /app
$STD /opt/calibre-web-automated/.venv/bin/python -c "import json;p='/opt/calibre-web-automated/dirs.json';d=json.load(open(p));json.dump(d,open(p,'w'),indent=4)"
msg_ok "Set Up Calibre-Web Automated"

msg_info "Creating Services"
cat <<EOF >/etc/systemd/system/cwa-init.service
[Unit]
Description=Calibre-Web Automated Initialization
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/bin/with-contenv bash /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/cwa-init/run

[Install]
WantedBy=multi-user.target
EOF
cat <<EOF >/etc/systemd/system/calibre-web-automated.service
[Unit]
Description=Calibre-Web Automated Web Interface
After=network-online.target cwa-init.service cwa-auto-library.service
Requires=cwa-init.service cwa-auto-library.service

[Service]
Type=simple
User=abc
Group=abc
WorkingDirectory=/opt/calibre-web-automated
Environment=CALIBRE_DBPATH=/config
Environment=PATH=/opt/calibre-web-automated/.venv/bin:/usr/local/bin:/usr/bin:/bin
ExecStart=/opt/calibre-web-automated/.venv/bin/python /opt/calibre-web-automated/cps.py
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
cat <<EOF >/etc/systemd/system/cwa-ingest-service.service
[Unit]
Description=Calibre-Web Automated Book Ingest Service
After=calibre-web-automated.service
Requires=calibre-web-automated.service

[Service]
Type=simple
ExecStart=/usr/bin/with-contenv bash /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/cwa-ingest-service/run
WorkingDirectory=/cwa-book-ingest
Environment=CWA_WATCH_MODE=poll
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
cat <<EOF >/etc/systemd/system/metadata-change-detector.service
[Unit]
Description=Calibre-Web Automated Metadata Change Detector
After=calibre-web-automated.service
Requires=calibre-web-automated.service

[Service]
Type=simple
ExecStart=/usr/bin/with-contenv bash /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/metadata-change-detector/run
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
cat <<EOF >/etc/systemd/system/cwa-auto-zipper.service
[Unit]
Description=Calibre-Web Automated Daily Backup Zipper
After=cwa-init.service
Requires=cwa-init.service

[Service]
Type=simple
ExecStart=/usr/bin/with-contenv bash /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/cwa-auto-zipper/run
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
cat <<EOF >/etc/systemd/system/cwa-auto-library.service
[Unit]
Description=Calibre-Web Automated Library Auto-Detect
After=cwa-init.service
Requires=cwa-init.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/bin/with-contenv bash /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/cwa-auto-library/run

[Install]
WantedBy=multi-user.target
EOF
cat <<EOF >/etc/systemd/system/cwa-process-recovery.service
[Unit]
Description=Calibre-Web Automated Process Recovery and Cleanup
After=cwa-init.service
Requires=cwa-init.service

[Service]
Type=oneshot
ExecStart=/usr/bin/with-contenv bash /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/cwa-process-recovery/run

[Install]
WantedBy=multi-user.target
EOF
cat <<EOF >/etc/systemd/system/cwa-checksum-backfill.service
[Unit]
Description=Calibre-Web Automated KOReader Checksum Backfill
After=calibre-web-automated.service
Requires=calibre-web-automated.service

[Service]
Type=oneshot
ExecStart=/usr/bin/with-contenv bash /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/cwa-checksum-backfill/run

[Install]
WantedBy=multi-user.target
EOF
systemctl enable -q --now cwa-init.service calibre-web-automated.service cwa-ingest-service.service metadata-change-detector.service cwa-auto-zipper.service cwa-auto-library.service cwa-process-recovery.service cwa-checksum-backfill.service
msg_ok "Created Services"

motd_ssh
customize
cleanup_lxc
