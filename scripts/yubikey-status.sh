#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/yubikey-status.sh
# @description Report the hardware-key (YubiKey/FIDO2) readiness for SSH
#              identity and signing: OpenSSH sk support, FIDO2 keys,
#              allowed_signers entries and the ssh-agent.
# @author      ca971
# @license     MIT
# @since       2026-12-24
# @see         docs/YUBIKEY.md, justfile
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

printf '== YubiKey / FIDO2 identity ==\n'

if grep -q 'sk-ssh-ed25519' <<<"$(ssh -Q key 2>/dev/null)"; then
  printf 'ssh fido2 support: OK\n'
else
  printf 'ssh fido2 support: missing (OpenSSH without sk- support)\n'
fi

shopt -s nullglob
keys=()
for pub in "$HOME"/.ssh/*.pub "$HOME"/.ssh/keys/*.pub; do
  case "$(awk '{print $1}' "$pub" 2>/dev/null)" in
    sk-ssh-ed25519@openssh.com | sk-ecdsa-sha2-nistp256@openssh.com) keys+=("$pub") ;;
  esac
done
if [ "${#keys[@]}" -gt 0 ]; then
  printf 'fido2 ssh keys: %s\n' "${#keys[@]}"
  for key in "${keys[@]}"; do
    printf '  %s\n' "$(basename "$key")"
    blob=$(awk '{print $2}' "$key" 2>/dev/null || true)
    if [ -n "$blob" ] && grep -qF "$blob" "$HOME/.ssh/allowed_signers" 2>/dev/null; then
      printf '    allowed_signers: yes\n'
    else
      printf '    allowed_signers: no\n'
    fi
  done
else
  printf 'fido2 ssh keys: none (see docs/YUBIKEY.md)\n'
fi

if command -v ykman >/dev/null 2>&1; then
  serials=$(ykman list --serials 2>/dev/null | tr '\n' ' ')
  printf 'yubikeys: %s\n' "${serials:-none detected}"
else
  printf 'yubikey detection: ykman not installed (optional)\n'
fi

if grep -q 'sk-ssh-ed25519' <<<"$(ssh-add -l 2>/dev/null)"; then
  printf 'ssh-agent: fido2 key loaded\n'
else
  printf 'ssh-agent: no fido2 key loaded\n'
fi

exit 0
