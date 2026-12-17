#!/usr/bin/env bats

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-packages.XXXXXX")
  fakebin="$tmp/bin"
  log="$tmp/calls"
  mkdir -p "$fakebin"
  : > "$log"
  export LOG="$log"

  cat > "$fakebin/uname" <<'EOF'
#!/bin/sh
printf '%s\n' "${FAKE_OS:-Darwin}"
EOF
  cat > "$fakebin/brew" <<'EOF'
#!/bin/sh
printf 'brew %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/mas" <<'EOF'
#!/bin/sh
printf 'mas %s\n' "$*" >> "$LOG"
if [ "${1:-}" = "list" ]; then
  printf '%s\n' '123 Test App'
fi
EOF
  cat > "$fakebin/code" <<'EOF'
#!/bin/sh
printf 'code %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/uv" <<'EOF'
#!/bin/sh
printf 'uv %s\n' "$*" >> "$LOG"
EOF
  chmod +x "$fakebin"/*
  export PATH="$fakebin:$PATH"
}

teardown() {
  rm -rf "$tmp"
}

@test "macOS package installation calls the Brew, mas, VS Code and uv manifests" {
  export FAKE_OS=Darwin
  run bash "$repo/scripts/install-packages.sh"
  [ "$status" -eq 0 ]
  grep -Fq "brew bundle --file $repo/manifests/Brewfile" "$log"
  grep -Fq "brew bundle --file $repo/manifests/Brewfile.mas" "$log"
  grep -Fq "brew bundle --file $repo/manifests/Brewfile.vscode" "$log"
  grep -Fq "uv tool install --force ansible==14.7.0" "$log"
  grep -Fq "uv tool install --force yt-dlp[default,curl-cffi,deno]==2026.12.12 --with bgutil-ytdlp-pot-provider" "$log"
}

@test "Linux package installation skips Brew but still installs uv tools" {
  export FAKE_OS=Linux
  run bash "$repo/scripts/install-packages.sh"
  [ "$status" -eq 0 ]
  ! grep -Fq "brew bundle" "$log"
  grep -Fq "uv tool install --force ansible==14.7.0" "$log"
}
