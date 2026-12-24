# Changelog

All notable changes to the dotfiles are recorded here. Format follows
[Keep a Changelog](https://keepachangelog.com/) and the project uses
Conventional Commits.

## 2026-12-24

### Added
- YubiKey 5C NFC hardware identity runbook (`docs/YUBIKEY.md`) and
  `just yubikey-status` / doctor check.
- FreeBSD pkg-only bootstrap clean-room (bootstrap + doctor green).
- WSL job runs the full `just check` inside a real WSL distribution.
- Windows native support: `install.ps1`, winget manifest, profile loader,
  clean-room job, windows-x64 lock entries, full PowerShell profile load test.
- FreeBSD / OpenBSD / NetBSD support (detection, manifests, installers, VMs).
- Versions snapshot reference, `just versions-diff`, `just versions-age`.
- Update-review workflow, Dependabot (grouped), arm64 CI job, macOS capacity
  auto-retry, `CONTRIBUTING.md`, `SECURITY.md`, this changelog.
- platform-module doctor check; versions-age doctor warning.

### Changed
- `bootstrap.sh --fast` idempotent path; `just drift`; `just stale-report` /
  `stale-clean`; `just backup-local` / `restore-local`; `dot update`.

### Fixed
- LazyVim `lazyvim.json` drift is ignored by chezmoi (prettier conflict).
- Various BSD/Windows/WSL first-run fixes.
