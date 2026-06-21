#!/usr/bin/env bash
set -euo pipefail

pass=0
fail=0

check() {
  local name="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo "OK   ${name}"
    pass=$((pass + 1))
  else
    echo "FAIL ${name}"
    fail=$((fail + 1))
  fi
}

check_shell() {
  local name="$1"
  shift
  if bash -c "$*" >/dev/null 2>&1; then
    echo "OK   ${name}"
    pass=$((pass + 1))
  else
    echo "FAIL ${name}"
    fail=$((fail + 1))
  fi
}

echo "=== Cursor homelab worker health check ==="
echo

check "Worker service active" systemctl is-active --quiet cursor-agent-worker.service
check "Worker enabled on boot" systemctl is-enabled --quiet cursor-agent-worker.service
check_shell "Worker restarts after failure" '[[ "$(systemctl show -p Restart --value cursor-agent-worker.service)" == "always" ]]'
check_shell "Worker waits for network-online" '[[ " $(systemctl show -p After --value cursor-agent-worker.service) " == *" network-online.target "* ]]'
check "Reconnect timer enabled on boot" systemctl is-enabled --quiet cursor-agent-worker-reconnect.timer
check "Reconnect timer active" systemctl is-active --quiet cursor-agent-worker-reconnect.timer
check "Cursor CLI logged in" /DATA/.local/bin/agent status
check "HTTPS to api2.cursor.sh" curl -fsS -o /dev/null https://api2.cursor.sh/
check "Git repo initialized" git -C /DATA/projects/my-app rev-parse --git-dir

origin="$(git -C /DATA/projects/my-app remote get-url origin 2>/dev/null || true)"
if [[ -n "${origin}" && "${origin}" != *"YOUR_USERNAME"* ]]; then
  echo "OK   Git remote configured (${origin})"
  pass=$((pass + 1))
else
  echo "FAIL Git remote missing or still placeholder"
  fail=$((fail + 1))
fi

echo
/DATA/.local/bin/agent worker debug 2>&1 | sed -n '1,20p'

echo
echo "Summary: ${pass} passed, ${fail} failed"
if [[ "${fail}" -gt 0 ]]; then
  exit 1
fi
