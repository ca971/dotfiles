#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/nano.bats
# @description Bats tests for the GNU nano configuration and audit scorecard.
# @author      ca971
# @license     MIT
# @since       2026-12-30
# @see         home/dot_config/nano/nanorc.tmpl, docs/NANO-AUDIT.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "nano configuration is deployed with Catppuccin colours and syntaxes" {
  [ -f "$HOME/.config/nano/nanorc" ]
  grep -Eq '^include "/(opt/homebrew|usr)/share/nano/\*\.nanorc"$' "$HOME/.config/nano/nanorc"
  grep -Fq 'set linenumbers' "$HOME/.config/nano/nanorc"
  grep -Fq 'set mouse' "$HOME/.config/nano/nanorc"
  grep -Fq 'set historylog' "$HOME/.config/nano/nanorc"
  grep -Fq 'set minibar' "$HOME/.config/nano/nanorc"
  grep -Fq 'set guidestripe 100' "$HOME/.config/nano/nanorc"
  grep -Fq 'set titlecolor bold,mauve,black' "$HOME/.config/nano/nanorc"
  grep -Fq 'set statuscolor bold,mint,black' "$HOME/.config/nano/nanorc"
  grep -Fq 'syntax toml "\.toml$"' "$HOME/.config/nano/nanorc"
  grep -Fq 'syntax justfile' "$HOME/.config/nano/nanorc"
  ! grep -Fq '{{' "$HOME/.config/nano/nanorc"
  grep -Fq 'brew "nano"' "$repo/manifests/sources/Brewfile"
  grep -Fq 'brew "nano"' "$repo/manifests/Brewfile"
  grep -Fq 'NANO-AUDIT.md' "$repo/README.md"
}

@test "nano loads the managed configuration without mistakes" {
  command -v nano >/dev/null || skip "nano is not installed"
  nano --version 2>/dev/null | grep -qE 'GNU nano, version 9\.' || skip "GNU nano 9.x is not installed"
  run python3 - "$HOME/.config/nano/nanorc" <<'PY'
import fcntl
import os
import pty
import select
import signal
import struct
import sys
import tempfile
import termios
import time

config = sys.argv[1]
directory = tempfile.mkdtemp()
samples = []
toml = os.path.join(directory, "sample.toml")
with open(toml, "w") as handle:
    handle.write('title = "demo"\n[table]\nflag = true\nn = 42\n')
samples.append(toml)
justfile = os.path.join(directory, "justfile")
with open(justfile, "w") as handle:
    handle.write('default:\n    echo "hi {{ name }}"\nbuild: default\n    cargo build\n')
samples.append(justfile)

for path in samples:
    pid, fd = pty.fork()
    if pid == 0:
        os.environ["TERM"] = "xterm-256color"
        os.execvp("nano", ["nano", "-f", config, path])
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 100, 0, 0))
    output = b""
    start = time.time()
    while time.time() - start < 1.5:
        ready, _, _ = select.select([fd], [], [], 0.2)
        if ready:
            try:
                data = os.read(fd, 65536)
            except OSError:
                break
            if not data:
                break
            output += data
    try:
        os.kill(pid, signal.SIGKILL)
        os.waitpid(pid, 0)
    except OSError:
        pass
    text = output.decode("utf-8", "replace")
    assert "Mistakes" not in text, text[:400]
PY
  [ "$status" -eq 0 ]
}

@test "nano audit scorecard reaches 9.5/10" {
  [ -f "$repo/docs/NANO-AUDIT.md" ]
  grep -Fq 'Weighted total' "$repo/docs/NANO-AUDIT.md"
  python3 - "$repo/docs/NANO-AUDIT.md" <<'PY'
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()
rows = re.findall(r"^\| ([^|]+) \| (\d+) \| ([\d.]+) \|", text, re.M)
assert rows, "scorecard rows not found"
weight = sum(int(w) for _, w, _ in rows)
assert weight == 100, weight
total = sum(int(w) * float(s) for _, w, s in rows) / 100
assert total >= 9.5, total
PY
}
