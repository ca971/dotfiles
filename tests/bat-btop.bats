#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/bat-btop.bats
# @description Bats tests for the bat and btop configurations, their vendored
#              themes and the audit scorecards.
# @author      ca971
# @license     MIT
# @since       2026-12-29
# @see         home/dot_config/bat/, home/dot_config/btop/, docs/BAT-AUDIT.md, docs/BTOP-AUDIT.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "bat configuration and themes are deployed" {
  [ -f "$HOME/.config/bat/config" ]
  [ -d "$HOME/.config/bat/themes" ]
  grep -Fq -- '--theme="Catppuccin Mocha"' "$HOME/.config/bat/config"
  grep -Fq -- '--theme-dark="Catppuccin Mocha"' "$HOME/.config/bat/config"
  grep -Fq -- '--theme-light="Catppuccin Latte"' "$HOME/.config/bat/config"
  grep -Fxq -- '--style="numbers,changes,header,header-filesize,grid"' "$HOME/.config/bat/config"
  grep -Fq -- '--italic-text=always' "$HOME/.config/bat/config"
  grep -Fq -- '--tabs=2' "$HOME/.config/bat/config"
  grep -Fq -- '--pager="less -FRX"' "$HOME/.config/bat/config"
  grep -Fq -- '--diff-context=4' "$HOME/.config/bat/config"
  [ "$(grep -c '^--map-syntax ' "$HOME/.config/bat/config")" -ge 20 ]
  for theme in "Catppuccin Mocha" "Catppuccin Latte" "Catppuccin Frappe" "Catppuccin Macchiato" \
    "TokyoNight Night" "TokyoNight Storm" "TokyoNight Day" \
    "Kanagawa Wave" "Kanagawa Dragon" "Kanagawa Lotus"; do
    [ -f "$HOME/.config/bat/themes/$theme.tmTheme" ]
  done
  python3 - "$HOME/.config/bat/themes" <<'PY'
import plistlib
import sys
from pathlib import Path

themes = sorted(Path(sys.argv[1]).glob("*.tmTheme"))
assert len(themes) == 10, len(themes)
for path in themes:
    with open(path, "rb") as handle:
        data = plistlib.load(handle)
    assert data.get("name"), path.name
    assert len(data.get("settings", [])) >= 10, path.name
PY
  [ -x "$repo/home/run_onchange_after_bat-cache.sh.tmpl" ]
  grep -Fq 'bat cache --build' "$repo/home/run_onchange_after_bat-cache.sh.tmpl"
  grep -Fq 'include "../home/dot_config/bat/themes/Catppuccin Mocha.tmTheme"' \
    "$repo/home/run_onchange_after_bat-cache.sh.tmpl"
  ! grep -Fq 'BAT_STYLE' "$repo/definitions/env.toml"
  grep -Fq 'BAT_THEME = { value = "${BAT_THEME:-Catppuccin Mocha}"' "$repo/definitions/env.toml"
}

@test "bat loads the deployed config and themes" {
  command -v bat >/dev/null || skip "bat is not installed"
  run bat cache --build
  [ "$status" -eq 0 ]
  run bat --list-themes
  [ "$status" -eq 0 ]
  for theme in "Catppuccin Mocha" "Catppuccin Latte" "TokyoNight Storm" "Kanagawa Wave" "Nord" "Dracula"; do
    [[ "$output" == *"$theme"* ]]
  done
  sample="$BATS_TEST_TMPDIR/sample.py"
  printf 'def hello(name):\n    return name\n' >"$sample"
  run env -u BAT_THEME -u BAT_STYLE COLORTERM=truecolor BAT_CONFIG_PATH="$HOME/.config/bat/config" \
    bat --color=always --style=plain "$sample"
  [ "$status" -eq 0 ]
  # Catppuccin Mocha keyword colour #cba6f7 = 203;166;247.
  [[ "$output" == *"203;166;247"* ]]
  run env -u BAT_THEME -u BAT_STYLE COLORTERM=truecolor BAT_CONFIG_PATH="$HOME/.config/bat/config" \
    bat --theme="TokyoNight Storm" --color=always --style=plain "$sample"
  [ "$status" -eq 0 ]
  [[ "$output" == *"187;154;247"* ]]
}

@test "btop configuration and themes are deployed" {
  [ -f "$HOME/.config/btop/btop.conf" ]
  grep -Fxq 'color_theme = "catppuccin_mocha"' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'vim_keys = true' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'proc_tree = true' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'proc_per_core = true' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'update_ms = 1000' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'clock_format = "%H:%M"' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'save_config_on_exit = false' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'nvml_measure_pcie_speeds = false' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'rsmi_measure_pcie_speeds = false' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'theme_background = true' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'truecolor = true' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'rounded_corners = true' "$HOME/.config/btop/btop.conf"
  grep -Fxq 'terminal_sync = true' "$HOME/.config/btop/btop.conf"
  python3 - "$HOME/.config/btop" <<'PY'
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
themes = sorted((root / "themes").glob("*.theme"))
names = {path.name for path in themes}
assert len(themes) >= 16, len(themes)
for required in (
    "catppuccin_mocha.theme",
    "catppuccin_latte.theme",
    "catppuccin_frappe.theme",
    "catppuccin_macchiato.theme",
    "tokyonight_night.theme",
    "tokyonight_storm.theme",
    "tokyonight_moon.theme",
    "tokyonight_day.theme",
    "kanagawa-wave.theme",
    "gruvbox_material_dark.theme",
    "everforest-dark-medium.theme",
    "nord.theme",
    "solarized_dark.theme",
    "dracula.theme",
):
    assert required in names, required
value_re = re.compile(r"^(#[0-9A-Fa-f]{2,6}|-1|[0-9 ]*)$")
for path in themes:
    keys = re.findall(r'^theme\[([^\]]+)\]="?([^"\n]*)"?', path.read_text(), re.M)
    assert len(keys) >= 36, (path.name, len(keys))
    for key, value in keys:
        assert value_re.match(value), (path.name, key, value)
PY
}

@test "btop launches with the managed configuration and theme" {
  command -v btop >/dev/null || skip "btop is not installed"
  python3 - "$HOME/.config/btop" <<'PY'
import fcntl
import hashlib
import os
import pty
import select
import struct
import sys
import termios
import time
from pathlib import Path

root = Path(sys.argv[1])
config = root / "btop.conf"
before = hashlib.sha256(config.read_bytes()).hexdigest()
pid, fd = pty.fork()
if pid == 0:
    os.environ["TERM"] = "xterm-256color"
    os.execvp("btop", ["btop", "--config", str(config), "--themes-dir", str(root / "themes")])
fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 120, 0, 0))
output = b""
start = time.time()
sent_quit = False
while time.time() - start < 6:
    ready, _, _ = select.select([fd], [], [], 0.2)
    if ready:
        try:
            data = os.read(fd, 65536)
        except OSError:
            break
        if not data:
            break
        output += data
    if not sent_quit and time.time() - start > 2.5:
        os.write(fd, b"q")
        sent_quit = True
os.waitpid(pid, 0)
text = output.decode("utf-8", "replace")
assert "ERROR" not in text, text[:200]
# Catppuccin Mocha: background #1e1e2e, text #cdd6f4, blue #89b4fa.
assert "30;30;46" in text, "catppuccin_mocha background not rendered"
assert "205;214;244" in text, "catppuccin_mocha text not rendered"
assert hashlib.sha256(config.read_bytes()).hexdigest() == before, "btop rewrote the managed config"
PY
}

@test "bat and btop audit scorecards reach 9.5/10" {
  for doc in "$repo/docs/BAT-AUDIT.md" "$repo/docs/BTOP-AUDIT.md"; do
    [ -f "$doc" ]
    grep -Fq 'Weighted total' "$doc"
  done
  python3 - "$repo/docs/BAT-AUDIT.md" "$repo/docs/BTOP-AUDIT.md" <<'PY'
import re
import sys

for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    rows = re.findall(r"^\| ([^|]+) \| (\d+) \| ([\d.]+) \|", text, re.M)
    assert rows, path
    weight = sum(int(weight) for _, weight, _ in rows)
    assert weight == 100, (path, weight)
    total = sum(int(weight) * float(score) for _, weight, score in rows) / 100
    assert total >= 9.5, (path, total)
PY
}
