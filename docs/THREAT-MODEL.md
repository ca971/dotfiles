<!--
@file        docs/THREAT-MODEL.md
@description Assets, adversaries, controls and residual risk for the dotfiles
              and their encrypted backups.
@author      ca971
@license     MIT
@since       2027-01-02
@see         docs/SECRETS.md, docs/BACKUP.md, docs/RESILIENCE.md
-->

# Threat model

## Assets

- the age identity and recovery key (`~/.config/age/`);
- YubiKey PIV/FIDO2 credentials, SSH keys and signing material;
- the `dot-secrets` vault and cached secrets;
- machine-local overrides (`local/`) and local Git identity;
- encrypted backups in pCloud and any secondary mirror;
- GitHub account, repository, Actions secrets and release artifacts;
- the workstation itself and the dotfiles configuration that bootstraps it.

## Adversaries and failure modes

| Threat | Primary controls |
| --- | --- |
| Lost or stolen laptop | age-encrypted backups, file permissions, full-disk encryption (host responsibility), secret cache TTL |
| pCloud account or transport compromise | client-side age encryption; only ciphertext, checksums and metadata leave the machine |
| GitHub repository compromise | signed commits/tags, protected `main`, no plaintext secrets, `gitleaks`, `Trivy`, pinned Actions |
| Malicious or compromised dependency | commit-SHA Actions, digest-pinned images, `mise.lock`, `uv.lock`, reviewed platform snapshot, `just security` |
| Backup corruption or silent upload failure | SHA-256 manifests/sidecars, `rclone check`, `_SUCCESS`, `just backup-health`, weekly restore drill, failure alerts |
| Wrong or missing identity | recovery key + YubiKey runbooks, `just restore-age-identity`, `just backup-drill` |
| Broken update or apply | `dot update --dry-run`, clean-tree guard, automatic rollback, `dot update --rollback` |
| Public inventory leakage | public app/package inventory is accepted; secrets stay encrypted or in `dot-secrets`; `local/` is gitignored and permission-audited |

## Security boundaries

- The repository is public; it must never contain private keys, tokens, raw
  sessions or plaintext `local/` overrides.
- Encryption/upload jobs need only public recipients and the rclone token;
  decrypt drills use the recovery identity or YubiKey.
- The YubiKey protects SSH authentication and age decryption; the separate
  daily signing key protects commits and has a TTL.
- Clean-room workflows use disposable homes and never touch the operator's
  live `$HOME`.

## Residual risk and open work

- Restoring the age identity on a brand-new machine still requires Proton
  Pass or the physical YubiKey; there is no cloud escrow by design.
- A second independent offsite mirror is supported through
  `BACKUP_SECONDARY_REMOTE` / `LOCAL_BACKUP_SECONDARY_REMOTE` but requires
  configuring a second provider with separate credentials.
- Homebrew/MAS/VS Code remain platform-managed reviewed snapshots rather than
  installer locks; BSD lacks a `mise.lock` target.
- Signature verification of pushed commits is opt-in (`verify_signatures`);
  turning it on requires every contributor to sign with a trusted key.
- No third-party security audit has been performed. The threat model and
  automated controls are the current evidence, not an external certification.
