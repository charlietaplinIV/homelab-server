#!/usr/bin/env bash
set -euo pipefail

# Links /DATA/projects/my-app to a GitHub repo and restarts the Cursor worker.
# Usage:
#   GITHUB_USER=yourname ./scripts/link-github.sh
#   GITHUB_USER=yourname GITHUB_TOKEN=ghp_... ./scripts/link-github.sh

REPO_DIR="/DATA/projects/my-app"
REPO_NAME="${GITHUB_REPO:-homelab-server}"
GITHUB_USER="${GITHUB_USER:-}"

if [[ -z "${GITHUB_USER}" ]]; then
  echo "Set GITHUB_USER to your GitHub username." >&2
  echo "Example: GITHUB_USER=alice ./scripts/link-github.sh" >&2
  exit 1
fi

cd "${REPO_DIR}"

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  git init -b main
fi

git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/${GITHUB_USER}/${REPO_NAME}.git"

if ! git config user.email >/dev/null; then
  git config user.email "spicytee0@gmail.com"
fi
if ! git config user.name >/dev/null; then
  git config user.name "Charlie"
fi

git add -A
if ! git diff --cached --quiet; then
  git commit -m "Sync homelab worker workspace"
fi

if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  git push "https://${GITHUB_TOKEN}@github.com/${GITHUB_USER}/${REPO_NAME}.git" main
  git branch --set-upstream-to=origin/main main 2>/dev/null || true
else
  echo "Pushing to GitHub (you may be prompted for credentials)..."
  echo "Use a GitHub Personal Access Token as the password if asked."
  git push -u origin main
fi

systemctl restart cursor-agent-worker.service
sleep 2
/DATA/.local/bin/agent worker debug

echo
echo "Done. Open:"
echo "https://cursor.com/agents#workerId=$(python3 - <<'PY'
import json
print(json.load(open('/DATA/.cursor/agent-cli-state.json'))['workerIdsByDisplayName'].get('homelab',''))
PY
)"
