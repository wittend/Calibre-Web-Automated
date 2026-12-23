#!/usr/bin/env bash
_CS_DEFAULT_URL="https://raw.githubusercontent.com/community-scripts/DevScripts/main"
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 community-scripts ORG
# Author: wittend (wittend)
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/crocodilestick/Calibre-Web-Automated

APP="Calibre-Web-Automated"
var_tags="${var_tags:-media;books;library}"
var_cpu="${var_cpu:-2}"
var_ram="${var_ram:-4096}"
var_disk="${var_disk:-16}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
var_arm64="${var_arm64:-yes}"
var_unprivileged="${var_unprivileged:-1}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -d /opt/calibre-web-automated ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  if check_for_gh_release "calibre-web-automated" "crocodilestick/Calibre-Web-Automated"; then
    msg_info "Stopping Calibre-Web Automated"
    systemctl stop calibre-web-automated cwa-ingest-service metadata-change-detector cwa-auto-zipper
    msg_ok "Stopped Calibre-Web Automated"

    create_backup /opt/calibre-web-automated/dirs.json

    CLEAN_INSTALL=1 CLEAN_INSTALL_KEEP="metadata_change_logs metadata_temp" fetch_and_deploy_gh_release "calibre-web-automated" "crocodilestick/Calibre-Web-Automated" "tarball"

    restore_backup

    msg_info "Rebuilding Python Environment"
    export UV_PYTHON_INSTALL_DIR="/opt/uv-python"
    PYTHON_VERSION="3.13" setup_uv
    $STD uv venv /opt/calibre-web-automated/.venv
    $STD uv pip install -p /opt/calibre-web-automated/.venv/bin/python -r /opt/calibre-web-automated/requirements.txt -r /opt/calibre-web-automated/optional-requirements.txt
    $STD uv pip install -p /opt/calibre-web-automated/.venv/bin/python "pyopenssl==24.2.1"
    msg_ok "Rebuilt Python Environment"

    msg_info "Finalizing Update"
    echo "$(cat ~/.calibre-web-automated)" >/app/CWA_RELEASE
    chmod +x /opt/calibre-web-automated/root/etc/s6-overlay/s6-rc.d/*/run
    $STD bash /opt/calibre-web-automated/scripts/compile_translations.sh
    cd /opt/calibre-web-automated/koreader/plugins
    $STD zip -r koplugin.zip cwasync.koplugin/
    cp koplugin.zip /opt/calibre-web-automated/cps/static/
    chmod 775 /opt/calibre-web-automated/cps/editbooks.py /opt/calibre-web-automated/cps/admin.py
    chown -R abc:abc /opt/calibre-web-automated
    $STD /opt/calibre-web-automated/.venv/bin/python -c "import json;p='/opt/calibre-web-automated/dirs.json';d=json.load(open(p));json.dump(d,open(p,'w'),indent=4)"
    msg_ok "Finalized Update"

    msg_info "Starting Calibre-Web Automated"
    systemctl start calibre-web-automated cwa-ingest-service metadata-change-detector cwa-auto-zipper
    msg_ok "Started Calibre-Web Automated"
    msg_ok "Updated successfully!"
  fi
  exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}http://${IP}:8083${CL}"
echo -e "${INFO}${YW}Default login: admin/admin123 - change it after the first login${CL}"
