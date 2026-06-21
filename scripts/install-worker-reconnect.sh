#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="${REPO_DIR:-/DATA/projects/my-app}"
SYSTEMD_DIR="${SYSTEMD_DIR:-/etc/systemd/system}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script as root so it can install systemd units." >&2
  exit 1
fi

chmod 0755 "${REPO_DIR}/scripts/worker-reconnect-check.sh"

install -m 0644 "${REPO_DIR}/systemd/cursor-agent-worker.service" \
  "${SYSTEMD_DIR}/cursor-agent-worker.service"
install -m 0644 "${REPO_DIR}/systemd/cursor-agent-worker-reconnect.service" \
  "${SYSTEMD_DIR}/cursor-agent-worker-reconnect.service"
install -m 0644 "${REPO_DIR}/systemd/cursor-agent-worker-reconnect.timer" \
  "${SYSTEMD_DIR}/cursor-agent-worker-reconnect.timer"

systemctl daemon-reload
systemctl enable --now cursor-agent-worker.service
systemctl enable --now cursor-agent-worker-reconnect.timer

if [[ "${RESTART_WORKER:-0}" == "1" ]]; then
  systemctl restart --no-block cursor-agent-worker.service
else
  echo "Leaving the running worker session in place."
  echo "Set RESTART_WORKER=1 to restart it after installing updated units."
fi

echo "Cursor homelab worker reconnect is installed."
systemctl --no-pager --full is-active cursor-agent-worker.service
systemctl --no-pager --full list-timers cursor-agent-worker-reconnect.timer
