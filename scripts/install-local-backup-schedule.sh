#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-local-backup-schedule.sh
# @description Install a daily user-level timer for the encrypted local
#              overrides backup (launchd on macOS, systemd user on Linux).
#              The scheduled run uses --once-per-day and skips decrypt
#              verification; restore drills remain interactive.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/backup-local-overrides.sh, docs/LOCAL-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
label="local.dotfiles.backup-local"
hour=10
minute=30
mode="install"
dry_run=0

usage() {
  cat <<'USAGE'
Usage: install-local-backup-schedule.sh [options]

  --hour N        backup hour 0..23 (default: 10)
  --minute N      backup minute 0..59 (default: 30)
  --dry-run       print the planned timer without installing
  --status        show the installed timer
  --uninstall     remove the timer
  -h, --help      show this help

macOS: ~/Library/LaunchAgents/local.dotfiles.backup-local.plist
Linux: ~/.config/systemd/user/dotfiles-backup-local.{service,timer}
USAGE
}

while (($#)); do
  case "$1" in
    --hour)
      hour="$2"
      shift 2
      ;;
    --minute)
      minute="$2"
      shift 2
      ;;
    --dry-run)
      dry_run=1
      shift
      ;;
    --status)
      mode="status"
      shift
      ;;
    --uninstall)
      mode="uninstall"
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'local-backup-schedule: unknown argument: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

if ! [[ "$hour" =~ ^([0-9]|1[0-9]|2[0-3])$ && "$minute" =~ ^[0-5]?[0-9]$ ]]; then
  printf 'local-backup-schedule: invalid schedule value\n' >&2
  exit 2
fi
hour_padded="$(printf '%02d' "$hour")"
minute_padded="$(printf '%02d' "$minute")"

backup_cmd="$repo_dir/bin/backup-local-overrides.sh --once-per-day --skip-decrypt-verify"
schedule_path="$HOME/.local/share/mise/shims:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
os="$(uname -s)"

if [ "$os" = "Darwin" ]; then
  launch_dir="$HOME/Library/LaunchAgents"
  log_dir="$HOME/Library/Logs"
  log_file="$log_dir/dotfiles-backup-local.log"
  plist="$launch_dir/$label.plist"
  if [ "$mode" = "status" ]; then
    if [ -f "$plist" ]; then
      printf 'plist: %s\n' "$plist"
      launchctl print "gui/$(id -u)/$label" 2>&1 | head -20 || true
    else
      printf 'local-backup-schedule: not installed (%s missing)\n' "$plist"
      exit 1
    fi
    exit 0
  fi
  if [ "$mode" = "uninstall" ]; then
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    rm -f -- "$plist"
    printf 'local-backup-schedule: removed %s\n' "$label"
    exit 0
  fi
  plist_content="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
<plist version=\"1.0\"><dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array>
    <string>/bin/sh</string><string>-c</string>
    <string>cd '$repo_dir' &amp;&amp; $backup_cmd &gt;&gt; '$log_file' 2&gt;&amp;1</string>
  </array>
  <key>StartCalendarInterval</key><dict>
    <key>Hour</key><integer>$hour</integer>
    <key>Minute</key><integer>$minute</integer>
  </dict>
  <key>EnvironmentVariables</key><dict>
    <key>PATH</key><string>$schedule_path</string>
    <key>BACKUP_ALERT_ON_FAILURE</key><string>1</string>
  </dict>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$log_file</string>
  <key>StandardErrorPath</key><string>$log_file</string>
</dict></plist>
"
  if ((dry_run)); then
    printf '%s' "$plist_content"
    exit 0
  fi
  mkdir -p "$launch_dir" "$log_dir"
  printf '%s' "$plist_content" >"$plist"
  chmod 644 "$plist"
  launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$plist"
  printf 'local-backup-schedule: installed daily backup %02d:%02d (%s)\n' \
    "$hour" "$minute" "$plist"
  exit 0
fi

if [ "$os" = "Linux" ]; then
  unit_dir="$HOME/.config/systemd/user"
  service="$unit_dir/dotfiles-backup-local.service"
  timer="$unit_dir/dotfiles-backup-local.timer"
  if [ "$mode" = "status" ]; then
    systemctl --user status dotfiles-backup-local.timer --no-pager 2>&1 | head -20 || true
    exit 0
  fi
  if [ "$mode" = "uninstall" ]; then
    systemctl --user disable --now dotfiles-backup-local.timer 2>/dev/null || true
    rm -f -- "$service" "$timer"
    systemctl --user daemon-reload 2>/dev/null || true
    printf 'local-backup-schedule: removed systemd user timer\n'
    exit 0
  fi
  service_content="[Unit]
Description=Encrypted local overrides backup to pCloud

[Service]
Type=oneshot
Environment=\"PATH=$schedule_path\"
Environment=\"BACKUP_ALERT_ON_FAILURE=1\"
ExecStart=$backup_cmd
"
  timer_content="[Unit]
Description=Daily encrypted local overrides backup

[Timer]
OnCalendar=*-*-* $hour_padded:$minute_padded:00
Persistent=true

[Install]
WantedBy=timers.target
"
  if ((dry_run)); then
    printf '%s\n%s\n' "$service_content" "$timer_content"
    exit 0
  fi
  mkdir -p "$unit_dir"
  printf '%s' "$service_content" >"$service"
  printf '%s' "$timer_content" >"$timer"
  systemctl --user daemon-reload
  systemctl --user enable --now dotfiles-backup-local.timer
  printf 'local-backup-schedule: installed systemd user timer (daily %02d:%02d)\n' \
    "$hour" "$minute"
  exit 0
fi

printf 'local-backup-schedule: unsupported OS: %s (use cron manually)\n' "$os" >&2
exit 1
