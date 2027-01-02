#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-backup-drill-schedule.sh
# @description Install a weekly restore-drill timer for the AI and local
#              backups and the total-loss recovery drill (launchd on macOS,
#              systemd user on Linux).
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/backup-drill.sh, docs/BACKUP.md, docs/LOCAL-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
label="local.dotfiles.backup-drill"
weekday=0
hour=12
minute=0
mode="install"
dry_run=0

usage() {
  cat <<'USAGE'
Usage: install-backup-drill-schedule.sh [options]

  --weekday N     weekday 0=Sunday..6=Saturday (default: 0)
  --hour N        drill hour 0..23 (default: 12)
  --minute N      drill minute 0..59 (default: 0)
  --dry-run       print the planned timer without installing
  --status        show the installed timer
  --uninstall     remove the timer
  -h, --help      show this help

macOS: ~/Library/LaunchAgents/local.dotfiles.backup-drill.plist
Linux: ~/.config/systemd/user/dotfiles-backup-drill.{service,timer}
USAGE
}

while (($#)); do
  case "$1" in
    --weekday)
      weekday="$2"
      shift 2
      ;;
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
      printf 'backup-drill-schedule: unknown argument: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

if ! [[ "$weekday" =~ ^[0-6]$ && "$hour" =~ ^([0-9]|1[0-9]|2[0-3])$ && "$minute" =~ ^[0-5]?[0-9]$ ]]; then
  printf 'backup-drill-schedule: invalid schedule value\n' >&2
  exit 2
fi
hour_padded="$(printf '%02d' "$hour")"
minute_padded="$(printf '%02d' "$minute")"

drill_cmd="$repo_dir/bin/backup-drill-all.sh --if-due-days 7"
schedule_path="$HOME/.local/share/mise/shims:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
os="$(uname -s)"
case "$weekday" in
  0) weekday_name=Sun ;;
  1) weekday_name=Mon ;;
  2) weekday_name=Tue ;;
  3) weekday_name=Wed ;;
  4) weekday_name=Thu ;;
  5) weekday_name=Fri ;;
  6) weekday_name=Sat ;;
esac

if [ "$os" = "Darwin" ]; then
  launch_dir="$HOME/Library/LaunchAgents"
  log_dir="$HOME/Library/Logs"
  log_file="$log_dir/dotfiles-backup-drill.log"
  plist="$launch_dir/$label.plist"
  if [ "$mode" = "status" ]; then
    if [ -f "$plist" ]; then
      printf 'plist: %s\n' "$plist"
      launchctl print "gui/$(id -u)/$label" 2>&1 | head -20 || true
    else
      printf 'backup-drill-schedule: not installed (%s missing)\n' "$plist"
      exit 1
    fi
    exit 0
  fi
  if [ "$mode" = "uninstall" ]; then
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    rm -f -- "$plist"
    printf 'backup-drill-schedule: removed %s\n' "$label"
    exit 0
  fi
  plist_content="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
<plist version=\"1.0\"><dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array>
    <string>/bin/sh</string><string>-c</string>
    <string>cd '$repo_dir' &amp;&amp; $drill_cmd &gt;&gt; '$log_file' 2&gt;&amp;1</string>
  </array>
  <key>StartCalendarInterval</key><dict>
    <key>Weekday</key><integer>$weekday</integer>
    <key>Hour</key><integer>$hour</integer>
    <key>Minute</key><integer>$minute</integer>
  </dict>
  <key>EnvironmentVariables</key><dict>
    <key>PATH</key><string>$schedule_path</string>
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
  printf 'backup-drill-schedule: installed weekly drill weekday=%s %02d:%02d (%s)\n' \
    "$weekday" "$hour" "$minute" "$plist"
  exit 0
fi

if [ "$os" = "Linux" ]; then
  unit_dir="$HOME/.config/systemd/user"
  service="$unit_dir/dotfiles-backup-drill.service"
  timer="$unit_dir/dotfiles-backup-drill.timer"
  if [ "$mode" = "status" ]; then
    systemctl --user status dotfiles-backup-drill.timer --no-pager 2>&1 | head -20 || true
    exit 0
  fi
  if [ "$mode" = "uninstall" ]; then
    systemctl --user disable --now dotfiles-backup-drill.timer 2>/dev/null || true
    rm -f -- "$service" "$timer"
    systemctl --user daemon-reload 2>/dev/null || true
    printf 'backup-drill-schedule: removed systemd user timer\n'
    exit 0
  fi
  service_content="[Unit]
Description=Encrypted backup restore drill and full recovery drill

[Service]
Type=oneshot
Environment=\"PATH=$schedule_path\"
ExecStart=$drill_cmd
"
  timer_content="[Unit]
Description=Weekly encrypted backup restore and full recovery drill

[Timer]
OnCalendar=$weekday_name *-*-* $hour_padded:$minute_padded:00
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
  systemctl --user enable --now dotfiles-backup-drill.timer
  printf 'backup-drill-schedule: installed systemd user timer (weekly %s %02d:%02d)\n' \
    "$weekday_name" "$hour" "$minute"
  exit 0
fi

printf 'backup-drill-schedule: unsupported OS: %s (use cron manually)\n' "$os" >&2
exit 1
