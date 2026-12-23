#!/usr/bin/env bash
# One-time patch for containers built before the web/auto-library ordering fix.
# Usage on the Proxmox host: bash fix-order.sh <CTID>
ctid="${1:?usage: fix-order.sh <CTID>}"
pct exec "$ctid" -- bash -s <<'EOF'
f=/etc/systemd/system/calibre-web-automated.service
sed -i 's/^After=.*/After=network-online.target cwa-init.service cwa-auto-library.service/' "$f"
sed -i 's/^Requires=.*/Requires=cwa-init.service cwa-auto-library.service/' "$f"
sed -i '/^Type=oneshot/a RemainAfterExit=yes' /etc/systemd/system/cwa-auto-library.service
systemctl daemon-reload
systemctl restart calibre-web-automated
sleep 3
systemctl is-active calibre-web-automated cwa-auto-library
EOF
