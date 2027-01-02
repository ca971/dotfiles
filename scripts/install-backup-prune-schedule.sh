#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-backup-prune-schedule.sh
# @description Install a weekly user-level timer that prunes old local-override
#              backups with a count + minimum-age guard. macOS uses launchd,
#              Linux uses a systemd user timer. Dry-run/status/uninstall are
#              supported; the job only deletes matching archives and sidecars.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         bin/prune-local-backups.sh, docs/LOCAL-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
label="local.dotfiles.backup-prune"
keep=10
min_age_days=7
weekday=0
hour=3
minute=30
mode="install"
dry_run=0

usage() {
  cat <<'USAGE'
Usage: install-backup-prune-schedule.sh [options]

  --keep N            keep the N newest archives (default: 10)
  --min-age-days N    never prune archives younger than N days (default: 7)
  --weekday N         weekday 0=Sunday..6=Saturday for macOS (default: 0)
  --hour N            hour 0..23 (default: 3)
  --minute N          minute 0..59 (default: 30)
  --dry-run           print the planned configuration, do not install
  --status            show the installed timer status
  --uninstall         remove the user timer
  -h, --help          show this help

macOS: ~/Library/LaunchAgents/local.dotfiles.backup-prune.plist
Linux: ~/.config/systemd/user/dotfiles-backup-prune.{service,timer}
USAGE
}

while (($#)); do
  case "$1" in
    --keep)
      keep="$2"; shift 2
      ;;
    --min-age-days)
      min_age_days="$2"; shift 2
      ;;
    --weekday)
      weekday="$2"; shift 2
      ;;
    --hour)
      hour="$2"; shift 2
      ;;
    --minute)
      minute="$2"; shift 2
      ;;
    --dry-run)
      dry_run=1; shift
      ;;
    --status)
      mode="status"; shift
      ;;
    --uninstall)
      mode="uninstall"; shift
      ;;
    -h | --help)
      usage; exit 0
      ;;
    *)
      printf 'backup-prune-schedule: unknown argument: %s\n' "$1" >&2; exit 2
      ;;
  esac
done

if ! [[ "$keep" =~ ^[1-9][0-9]*$ && "$min_age_days" =~ ^[0-9]+$ && "$weekday" =~ ^[0-6]$ && "$hour" =~ ^([0-9]|1[0-9]|2[0-3])$ && "$minute" =~ ^[0-5]?[0-9]$ ]]; then
  printf 'backup-prune-schedule: invalid retention or schedule value\n' >&2
  exit 2
fi
hour_padded="$(printf '%02d' "$hour")"
minute_padded="$(printf '%02d' "$minute")"

prune_cmd="$repo_dir/bin/prune-local-backups.sh --keep $keep --min-age-days $min_age_days --yes"
os="$(uname -s)"

if [ "$os" = "Darwin" ]; then
  plist="$HOME/Library/LaunchAgents/$label.plist"
  log_dir="$HOME/Library/Logs"
  log_file="$log_dir/dotfiles-backup-prune.log"
  if [ "$mode" = "status" ]; then
    if [ -f "$plist" ]; then
      printf 'plist: %s\n' "$plist"
      launchctl print "gui/$(id -u)/$label" 2>&1 | head -20 || true
    else
      printf 'backup-prune-schedule: not installed (%s missing)\n' "$plist"
      exit 1
    fi
    exit 0
  fi
  if [ "$mode" = "uninstall" ]; then
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    rm -f -- "$plist"
    printf 'backup-prune-schedule: removed %s\n' "$label"
    exit 0
  fi
  plist_content="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
<plist version=\"1.0\"><dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array>
    <string>/bin/sh</string><string>-c</string>
    <string>cd '$repo_dir' &amp;&amp; $prune_cmd &gt;&gt; '$log_file' 2&gt;&amp;1</string>
  </array>
  <key>StartCalendarInterval</key><dict>
    <key>Weekday</key><integer>$weekday</integer>
    <key>Hour</key><integer>$hour</integer>
    <key>Minute</key><integer>$minute</integer>
  </dict>
  <key>RunAtLoad</key><false/>
  <key>StandardOutPath</key><string>$log_file</string>
  <key>StandardErrorPath</key><string>$log_file</string>
</dict></plist>
"
  if ((dry_run)); then
    printf '%s\n' "$plist_content"
    exit 0
  fi
  mkdir -p "$HOME/Library/LaunchAgents" "$log_dir"
  printf '%s' "$plist_content" >"$plist"
  chmod 644 "$plist"
  launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$plist"
  printf 'backup-prune-schedule: installed %s (weekly weekday=%s %02d:%02d, keep=%s, min-age-days=%s)\n' \
    "$plist" "$weekday" "$hour" "$minute" "$keep" "$min_age_days"
  exit 0
fi

if [ "$os" = "Linux" ]; then
  unit_dir="$HOME/.config/systemd/user"
  service="$unit_dir/dotfiles-backup-prune.service"
  timer="$unit_dir/dotfiles-backup-prune.timer"
  if [ "$mode" = "status" ]; then
    systemctl --user status dotfiles-backup-prune.timer --no-pager 2>&1 | head -20 || true
    exit 0
  fi
  if [ "$mode" = "uninstall" ]; then
    systemctl --user disable --now dotfiles-backup-prune.timer 2>/dev/null || true
    rm -f -- "$service" "$timer"
    systemctl --user daemon-reload 2>/dev/null || true
    printf 'backup-prune-schedule: removed systemd user timer\n'
    exit 0
  fi
  service_content="[Unit]
Description=Prune old dotfiles local-override backups

[Service]
Type=oneshot
ExecStart=$prune_cmd
"
  timer_content="[Unit]
Description=Weekly dotfiles local-override backup prune

[Timer]
OnCalendar=Sun *-*-* $hour_padded:$minute_padded:00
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
  systemctl --user enable --now dotfiles-backup-prune.timer
  printf 'backup-prune-schedule: installed systemd user timer (weekly Sun %02d:%02d, keep=%s, min-age-days=%s)\n' \
    "$hour" "$minute" "$keep" "$min_age_days"
  exit 0
fi

printf 'backup-prune-schedule: unsupported OS: %s (use cron manually)\n' "$os" >&2
exit 1
