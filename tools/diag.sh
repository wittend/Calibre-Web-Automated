#!/usr/bin/env bash
# Read-only diagnostics for a CWA container showing the database-error page.
# Usage on the Proxmox host: bash diag.sh <CTID>
ctid="${1:?usage: diag.sh <CTID>}"
pct exec "$ctid" -- bash -s <<'EOF'
echo "== library dir:"
ls -la /calibre-library/
echo "== dirs.json:"
cat /opt/calibre-web-automated/dirs.json
echo "== app.db calibre settings:"
sqlite3 /config/app.db "select key,value from settings where key like '%calibre%' or key like '%dir%';"
echo "== auto-library log:"
journalctl -u cwa-auto-library --no-pager | tail -8
echo "== web log tail:"
journalctl -u calibre-web-automated --no-pager | tail -15
EOF
