#!/usr/bin/env bats
# @file        tests/platform-lock.bats
# @description Bats checks for the per-platform package lockfile generator and
#              drift checker (Homebrew, MAS, VS Code).
# @author      ca971
# @license     MIT
# @since       2026-12-31

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-platform-lock.XXXXXX")
  cat >"$tmp/snapshot" <<'SNAP'
brew-formula	git	2.56.0
brew-cask	amphetamine	5.3.2
mas	Amphetamine	5.3.2	937984704
vscode	openai.chatgpt	26.1218.102019
SNAP
}

teardown() {
  rm -rf "$tmp"
}

@test "platform-lock generates a per-platform lockfile and detects drift" {
  run python3 "$repo/scripts/platform-lock.py" --platform test-platform --snapshot "$tmp/snapshot" --output "$tmp/lock.json"
  [ "$status" -eq 0 ]
  python3 - "$tmp/lock.json" <<'PY'
import json
import sys
data = json.load(open(sys.argv[1]))
entry = data["platforms"]["test-platform"]
assert entry["homebrew_formulae"]["git"] == "2.56.0"
assert entry["homebrew_casks"]["amphetamine"] == "5.3.2"
assert entry["mas_apps"]["Amphetamine"] == {"version": "5.3.2", "id": "937984704"}
assert entry["vscode_extensions"]["openai.chatgpt"] == "26.1218.102019"
PY

  run python3 "$repo/scripts/platform-lock.py" --platform test-platform --snapshot "$tmp/snapshot" --output "$tmp/lock.json" --check
  [ "$status" -eq 0 ]
  [[ "$output" == *"platform-lock: OK"* ]]

  sed -i.bak 's/git\t2.56.0/git\t2.56.1/' "$tmp/snapshot"
  run python3 "$repo/scripts/platform-lock.py" --platform test-platform --snapshot "$tmp/snapshot" --output "$tmp/lock.json" --check
  [ "$status" -ne 0 ]
  [[ "$output" == *"drift detected"* ]]
}
