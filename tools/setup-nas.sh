#!/usr/bin/env bash
# Mount the NAS shares on the Proxmox host and pass them into the CWA container.
# Usage on the Proxmox host (root): bash setup-nas.sh [CTID]
set -e
ctid="${1:-121}"
nas="10.0.0.248"

mkdir -p /mnt/calibre-library /mnt/ebook-inbox
grep -q calibre-library /etc/fstab || cat >> /etc/fstab <<EOF
$nas:/volume2/calibre-library /mnt/calibre-library nfs defaults,_netdev,x-systemd.automount,nofail 0 0
$nas:/volume2/ebook-inbox /mnt/ebook-inbox nfs defaults,_netdev,x-systemd.automount,nofail 0 0
EOF
systemctl daemon-reload
mount /mnt/calibre-library || true
mount /mnt/ebook-inbox || true
chown 1000:1000 /mnt/calibre-library /mnt/ebook-inbox

pct exec "$ctid" -- mkdir -p /mnt/calibre-library /mnt/ebook-inbox
pct set "$ctid" -mp0 /mnt/calibre-library,mp=/mnt/calibre-library
pct set "$ctid" -mp1 /mnt/ebook-inbox,mp=/mnt/ebook-inbox
pct stop "$ctid"
pct start "$ctid"
sleep 10

pct exec "$ctid" -- runuser -u abc -- touch /mnt/calibre-library/.write-test
pct exec "$ctid" -- runuser -u abc -- rm -f /mnt/calibre-library/.write-test
echo "WRITE TEST OK"
pct exec "$ctid" -- findmnt -no TARGET,FSTYPE /mnt/calibre-library /mnt/ebook-inbox
