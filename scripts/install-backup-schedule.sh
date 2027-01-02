#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-backup-schedule.sh
# @description Install daily encrypted AI backups and weekly GFS pruning as
#              user-level timers (launchd on macOS, systemd user on Linux).
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         scripts/backup.py, definitions/backup.toml, docs/BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
backup_label="local.dotfiles.backup-ai"
prune_label="local.dotfiles.backup-ai-prune"
hour=10
minute=30
prune_hour=11
prune_minute=0
weekday=0
mode="install"
dry_run=0

usage() {
  cat <<'USAGE'
Usage: install-backup-schedule.sh [options]

  --hour N           backup hour 0..23 (default: 10)
  --minute N         backup minute 0..59 (default: 30)
  --prune-hour N     prune hour 0..23 (default: 11)
  --prune-minute N   prune minute 0..59 (default: 0)
  --weekday N        prune weekday 0=Sunday..6=Saturday (default: 0)
  --dry-run          print the planned timers without installing
  --status           show installed timers
  --uninstall        remove the timers
  -h, --help         show this help

macOS: ~/Library/LaunchAgents/local.dotfiles.backup-ai*.plist
Linux: ~/.config/systemd/user/dotfiles-backup-ai*.{service,timer}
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
    --prune-hour)
      prune_hour="$2"
      shift 2
      ;;
    --prune-minute)
      prune_minute="$2"
      shift 2
      ;;
    --weekday)
      weekday="$2"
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
      printf 'backup-schedule: unknown argument: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

if ! [[ "$hour" =~ ^([0-9]|1[0-9]|2[0-3])$ && "$minute" =~ ^[0-5]?[0-9]$ &&
  "$prune_hour" =~ ^([0-9]|1[0-9]|2[0-3])$ && "$prune_minute" =~ ^[0-5]?[0-9]$ &&
  "$weekday" =~ ^[0-6]$ ]]; then
  printf 'backup-schedule: invalid schedule value\n' >&2
  exit 2
fi
hour_padded="$(printf '%02d' "$hour")"
minute_padded="$(printf '%02d' "$minute")"
prune_hour_padded="$(printf '%02d' "$prune_hour")"
prune_minute_padded="$(printf '%02d' "$prune_minute")"

backup_cmd="$repo_dir/bin/backup-ai-memory.sh backup --once-per-day"
prune_cmd="$repo_dir/bin/backup-ai-memory.sh prune --yes --if-due-days 7"
schedule_path="$HOME/.local/share/mise/shims:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
os="$(uname -s)"

if [ "$os" = "Darwin" ]; then
  launch_dir="$HOME/Library/LaunchAgents"
  log_dir="$HOME/Library/Logs"
  log_file="$log_dir/dotfiles-backup-ai.log"
  backup_plist="$launch_dir/$backup_label.plist"
  prune_plist="$launch_dir/$prune_label.plist"
  if [ "$mode" = "status" ]; then
    for plist in "$backup_plist" "$prune_plist"; do
      if [ -f "$plist" ]; then
        printf 'plist: %s\n' "$plist"
      else
        printf 'backup-schedule: not installed (%s missing)\n' "$plist"
      fi
    done
    exit 0
  fi
  if [ "$mode" = "uninstall" ]; then
    launchctl bootout "gui/$(id -u)/$backup_label" 2>/dev/null || true
    launchctl bootout "gui/$(id -u)/$prune_label" 2>/dev/null || true
    rm -f -- "$backup_plist" "$prune_plist"
    printf 'backup-schedule: removed AI backup timers\n'
    exit 0
  fi
  backup_content="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
<plist version=\"1.0\"><dict>
  <key>Label</key><string>$backup_label</string>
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
  </dict>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$log_file</string>
  <key>StandardErrorPath</key><string>$log_file</string>
</dict></plist>
"
  prune_content="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
<plist version=\"1.0\"><dict>
  <key>Label</key><string>$prune_label</string>
  <key>ProgramArguments</key><array>
    <string>/bin/sh</string><string>-c</string>
    <string>cd '$repo_dir' &amp;&amp; $prune_cmd &gt;&gt; '$log_file' 2&gt;&amp;1</string>
  </array>
  <key>StartCalendarInterval</key><dict>
    <key>Weekday</key><integer>$weekday</integer>
    <key>Hour</key><integer>$prune_hour</integer>
    <key>Minute</key><integer>$prune_minute</integer>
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
    printf '%s\n%s\n' "$backup_content" "$prune_content"
    exit 0
  fi
  mkdir -p "$launch_dir" "$log_dir"
  printf '%s' "$backup_content" >"$backup_plist"
  printf '%s' "$prune_content" >"$prune_plist"
  chmod 644 "$backup_plist" "$prune_plist"
  launchctl bootout "gui/$(id -u)/$backup_label" 2>/dev/null || true
  launchctl bootout "gui/$(id -u)/$prune_label" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$backup_plist"
  launchctl bootstrap "gui/$(id -u)" "$prune_plist"
  printf 'backup-schedule: installed daily backup %02d:%02d and weekly prune weekday=%s %02d:%02d\n' \
    "$hour" "$minute" "$weekday" "$prune_hour" "$prune_minute"
  exit 0
fi

if [ "$os" = "Linux" ]; then
  unit_dir="$HOME/.config/systemd/user"
  backup_service="$unit_dir/dotfiles-backup-ai.service"
  backup_timer="$unit_dir/dotfiles-backup-ai.timer"
  prune_service="$unit_dir/dotfiles-backup-ai-prune.service"
  prune_timer="$unit_dir/dotfiles-backup-ai-prune.timer"
  if [ "$mode" = "status" ]; then
    systemctl --user status dotfiles-backup-ai.timer dotfiles-backup-ai-prune.timer --no-pager 2>&1 | head -30 || true
    exit 0
  fi
  if [ "$mode" = "uninstall" ]; then
    systemctl --user disable --now dotfiles-backup-ai.timer dotfiles-backup-ai-prune.timer 2>/dev/null || true
    rm -f -- "$backup_service" "$backup_timer" "$prune_service" "$prune_timer"
    systemctl --user daemon-reload 2>/dev/null || true
    printf 'backup-schedule: removed AI backup timers\n'
    exit 0
  fi
  backup_service_content="[Unit]
Description=Encrypted AI backup to pCloud

[Service]
Type=oneshot
Environment=\"PATH=$schedule_path\"
ExecStart=$backup_cmd
"
  backup_timer_content="[Unit]
Description=Daily encrypted AI backup

[Timer]
OnCalendar=*-*-* $hour_padded:$minute_padded:00
Persistent=true

[Install]
WantedBy=timers.target
"
  prune_service_content="[Unit]
Description=Prune old encrypted AI backups

[Service]
Type=oneshot
Environment=\"PATH=$schedule_path\"
ExecStart=$prune_cmd
"
  prune_timer_content="[Unit]
Description=Weekly encrypted AI backup prune

[Timer]
OnCalendar=Sun *-*-* $prune_hour_padded:$prune_minute_padded:00
Persistent=true

[Install]
WantedBy=timers.target
"
  if ((dry_run)); then
    printf '%s\n%s\n%s\n%s\n' "$backup_service_content" "$backup_timer_content" \
      "$prune_service_content" "$prune_timer_content"
    exit 0
  fi
  mkdir -p "$unit_dir"
  printf '%s' "$backup_service_content" >"$backup_service"
  printf '%s' "$backup_timer_content" >"$backup_timer"
  printf '%s' "$prune_service_content" >"$prune_service"
  printf '%s' "$prune_timer_content" >"$prune_timer"
  systemctl --user daemon-reload
  systemctl --user enable --now dotfiles-backup-ai.timer dotfiles-backup-ai-prune.timer
  printf 'backup-schedule: installed systemd user timers (daily %02d:%02d, weekly prune Sun %02d:%02d)\n' \
    "$hour" "$minute" "$prune_hour" "$prune_minute"
  exit 0
fi

printf 'backup-schedule: unsupported OS: %s (use cron/Kubernetes CronJob manually)\n' "$os" >&2
exit 1
