#!/usr/bin/env bash
# One-time repair for containers whose metadata.db was created empty by the
# web service before the unit-ordering fix. Usage: bash fix-library.sh <CTID>
ctid="${1:?usage: fix-library.sh <CTID>}"
pct exec "$ctid" -- bash -s <<'EOF'
systemctl stop calibre-web-automated cwa-ingest-service metadata-change-detector
rm -f /calibre-library/metadata.db /calibre-library/metadata.db-shm /calibre-library/metadata.db-wal
chown abc:abc /app
systemctl restart cwa-auto-library
systemctl restart calibre-web-automated cwa-ingest-service metadata-change-detector
sleep 5
ls -l /calibre-library/
curl -s -o /dev/null -w 'login: %{http_code}\n' http://127.0.0.1:8083/login
EOF
