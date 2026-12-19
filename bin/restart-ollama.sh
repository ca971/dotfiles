#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/restart-ollama.sh
# @description Restart Ollama.app when its daemon is stale after an app update.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         home/dot_config/topgrade.toml, bin/ollama-sync.py
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

[ "$(uname -s)" = "Darwin" ] || exit 0

app="/Applications/Ollama.app"
app_version=""
server_version=""

server_version() {
  curl -fsS --max-time 2 http://127.0.0.1:11434/api/version 2>/dev/null |
    sed -n 's/.*"version":"\([^"]*\)".*/\1/p'
}

[ -d "$app" ] || exit 0

app_version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' \
  "$app/Contents/Info.plist" 2>/dev/null || true)
server_version=$(server_version || true)

if [ -n "$app_version" ] && [ "$app_version" = "$server_version" ]; then
  printf '==> Ollama app and daemon already match (%s)\n' "$app_version"
  exit 0
fi

printf '==> Restarting Ollama (app %s, daemon %s)\n' \
  "${app_version:-unknown}" "${server_version:-stopped}"

pkill -x Ollama >/dev/null 2>&1 || true
pkill -f '/Applications/Ollama.app/Contents/Resources/ollama serve' \
  >/dev/null 2>&1 || true
sleep 1
open "$app"

for _ in {1..20}; do
  server_version=$(server_version || true)
  if [ -n "$server_version" ]; then
    printf '==> Ollama daemon ready (%s)\n' "$server_version"
    exit 0
  fi
  sleep 0.5
done

printf 'restart-ollama: Ollama daemon did not become ready\n' >&2
exit 1
