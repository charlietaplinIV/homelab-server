#!/usr/bin/env bash
set -euo pipefail

AGENT_BIN="${AGENT_BIN:-/DATA/.local/bin/agent}"
CURSOR_ENDPOINT="${CURSOR_ENDPOINT:-https://api2.cursor.sh/}"
SERVICE_NAME="${SERVICE_NAME:-cursor-agent-worker.service}"

log() {
  printf '%s %s\n' "$(date --iso-8601=seconds)" "$*"
}

require_command() {
  local command_name="$1"

  if ! command -v "${command_name}" >/dev/null 2>&1; then
    log "Missing required command: ${command_name}"
    exit 1
  fi
}

require_command curl
require_command systemctl

if [[ ! -x "${AGENT_BIN}" ]]; then
  log "Cursor agent binary is missing or not executable: ${AGENT_BIN}"
  exit 1
fi

if ! systemctl is-enabled --quiet "${SERVICE_NAME}"; then
  log "Enabling ${SERVICE_NAME} for boot reconnect"
  systemctl enable "${SERVICE_NAME}"
fi

if ! curl -fsS --max-time 10 -o /dev/null "${CURSOR_ENDPOINT}"; then
  log "Cursor API is not reachable yet; ${SERVICE_NAME} will keep retrying"
  exit 0
fi

if ! "${AGENT_BIN}" status >/dev/null 2>&1; then
  log "Cursor CLI is not logged in; run '${AGENT_BIN} login' before reconnect can work"
  exit 1
fi

if systemctl is-active --quiet "${SERVICE_NAME}"; then
  if ! debug_output="$("${AGENT_BIN}" worker debug 2>&1)"; then
    log "Worker debug failed; restarting ${SERVICE_NAME}"
    systemctl restart --no-block "${SERVICE_NAME}"
    exit 0
  fi

  visible_worker=0
  while IFS= read -r line; do
    if [[ "${line}" =~ Visibility[[:space:]]probe.*total=([0-9]+) ]] && (( BASH_REMATCH[1] > 0 )); then
      visible_worker=1
      break
    fi
  done <<< "${debug_output}"

  if [[ "${debug_output}" == *"Visibility probe"* && "${visible_worker}" -eq 0 ]]; then
    log "Worker is active but not visible to Cursor; restarting ${SERVICE_NAME}"
    systemctl restart --no-block "${SERVICE_NAME}"
    exit 0
  fi

  log "${SERVICE_NAME} is active"
  exit 0
fi

log "Starting inactive ${SERVICE_NAME}"
systemctl start "${SERVICE_NAME}"
