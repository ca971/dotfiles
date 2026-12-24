# Security policy

## Reporting

This is a personal dotfiles repository. Report a vulnerability privately:
open a GitHub security advisory on `ca971/dotfiles` or contact the maintainer
directly. Do not open a public issue for a security problem.

## Scope

In scope: the provisioning scripts (`install.sh`, `bootstrap.sh`, `install.ps1`),
the zsh/bash/fish/nushell/PowerShell configuration, the Git hooks, the GitHub
workflows, the encryption/backup scripts and the package manifests.

Out of scope: upstream tools themselves (report to their maintainers), and
machine-local files under `local/` (gitignored, never in Git).

## Secrets

No secret is committed: age-encrypted sources are ciphertext, the identities
live outside the repository (`~/.config/age/`), and the local overrides are
encrypted in `docs/LOCAL-BACKUP.md`. The YubiKey hardware identity procedure is
in `docs/YUBIKEY.md`.

## Supported versions

Only the current `main` is supported.
