<!--
@file        docs/SSH.md
@description Layout of ~/.ssh, the ssh client configuration model and the
              hardened sshd drop-in.
@author      ca971
@license     MIT
@since       2026-12-25
@see         docs/SSH-AGENT.md, docs/YUBIKEY.md, docs/GIT-CONFIG.md
-->

# SSH: layout, client and server

## Layout of `~/.ssh`

```text
~/.ssh/
├── config                 main config: Include config.d/*.conf then local.d/*.conf
├── config.d/              managed fragments
│   ├── 00-defaults.conf   Host * defaults (hardening, PQ KEX, multiplexing)
│   ├── 10-github.conf     GitHub (YubiKey sk keys)
│   └── 90-fallback.conf   gitlab, bitbucket, codeberg, sr.ht
├── local.d/               machine-local fragments (from local/ssh_config_*.conf)
├── keys/                  private keys, mode 600 (id_yubikey_1/2, id_signing_ed25519)
├── allowed_signers        Git commit signature verification
├── known_hosts            hashed (HashKnownHosts yes)
├── sockets/               ControlPath ~/.ssh/sockets/%C (0700)
├── agent/                 agent sockets
└── backups/               age-encrypted key backups
```

Private keys live under `keys/` (0700, files 0600, `.pub` 0644): the two
FIDO2 pairs `id_yubikey_1` (primary) and `id_yubikey_2` (backup YubiKey), plus
the daily software signing key `id_signing_ed25519` (passphrase in the
Keychain, loaded with `git signing-load`). Empty directories (`keys/`,
`agent/`, `backups/`) carry a `.keep` placeholder in the chezmoi source, so
the layout is reproduced on every new machine and platform.

## Client configuration

`~/.ssh/config` only includes the fragments:

```text
Include ~/.ssh/config.d/*.conf
Include ~/.colima/ssh_config*
Include ~/.config/colima/ssh_config*
Include ~/.ssh/local.d/*.conf
```

`00-defaults.conf` sets the `Host *` defaults:

- `AddKeysToAgent no` — the Apple ssh-agent cannot sign FIDO2 sk keys
  (`docs/YUBIKEY.md`); `ssh-keygen` talks to the YubiKey directly.
- `IdentitiesOnly yes`, `HashKnownHosts yes`, `StrictHostKeyChecking ask`,
  `UpdateHostKeys yes`.
- `ControlMaster auto`, `ControlPath ~/.ssh/sockets/%C`, global
  `ControlPersist 10m`; `git-ssh-auth` overrides the GitHub master's idle
  timeout (default `8h`).
- Post-quantum KEX first: `sntrup761x25519-sha512@openssh.com`, then
  `curve25519-sha256`; modern host-key algorithms, ciphers and ETM MACs only
  (portable across the OpenSSH versions in the CI).
- `Compression no`, `ForwardAgent no`, `ForwardX11 no`, `PermitLocalCommand no`.

Verify the effective configuration:

```sh
ssh -G github.com | grep -E '^(identityfile|addkeystoagent|kexalgorithms|controlpath) '
git-ssh-auth                    # PIN FIDO2 + touch; default ControlPersist=8h
git-ssh-auth 30m                # optional OpenSSH duration
```

If a push fails because an automated session cannot authenticate over SSH,
ask the user to run `git-ssh-auth` in an interactive terminal (default `8h`;
an optional duration such as `git-ssh-auth 12h` is accepted), enter the
FIDO2 PIN and touch the YubiKey, then retry `git push`. `ControlPersist` is
an idle timeout; an existing master keeps its original value. Do not silently
switch to HTTPS/`gh`; only use that fallback with explicit user approval.

## Server (sshd) hardening

`docs/sshd_config.d/99-dotfiles.conf` is a drop-in for macOS Remote Login
(`/etc/ssh/sshd_config.d/` is included by the system sshd_config). It enforces
key-only authentication, no root login, no forwarding/tunnelling, and short
session limits:

```sh
sudo install -m 644 docs/sshd_config.d/99-dotfiles.conf \
  /etc/ssh/sshd_config.d/99-dotfiles.conf
sudo sshd -t && sudo launchctl kickstart -k system/com.openssh.sshd
```

Enable Remote Login in System Settings → Sharing → Remote Login (or
`sudo systemsetup -setremotelogin on`). On macOS 27 `systemsetup -setremotelogin
on` fails with "requires Full Disk Access privileges"; in that case bootstrap
the launchd service instead:

```sh
sudo launchctl bootstrap system /System/Library/LaunchDaemons/ssh.plist
```

`systemsetup -getremotelogin` then reports `On`. The service is
socket-activated: the first connection generates the host keys. Add a public
key to `~/.ssh/authorized_keys` only if you need to log in to this machine
(the hardened config accepts publickey only).

## All platforms: `just sshd-hardening`

`scripts/sshd-hardening.sh` (also called by `bootstrap.sh` unless
`DOTFILES_SKIP_PACKAGES=1` or `DOTFILES_SKIP_SSHD=1`) deploys the same
hardening on every platform:

| Platform | Mechanism |
|---|---|
| macOS, Debian/Ubuntu, Fedora, Arch, WSL | drop-in `/etc/ssh/sshd_config.d/99-dotfiles.conf` (the main config includes `sshd_config.d`) |
| OpenBSD, NetBSD, stock FreeBSD | delimited block inserted before the first `Match` in `/etc/ssh/sshd_config` |
| no sshd installed (containers) | no-op |

It validates with `sshd -t`, reloads the service when it is running, and
`--enable` enables it (`launchctl bootstrap … ssh.plist` on macOS,
`systemctl enable --now sshd` on Linux, `rcctl`/`sysrc` on BSD).
`--dry-run` and `--no-reload` are available. The script re-execs itself with
sudo when not root.

```sh
just sshd-hardening          # install + validate + reload + enable
```

## Key hygiene

- `ssh-add -l` lists only non-FIDO2 keys (sk keys stay out of the agent).
- Retired keys: `id_signing_ed25519`, `id_github_ed25519`,
  `id_fallback_ed25519`, `id_personal_ed25519`, `id_work_ed25519`,
  `id_router_ed25519`, `id_ed25519`, `id_rsa`, `id_ecdsa` (removed 2026-12-25).
- `just yubikey-status` checks the FIDO2 identity; `git signing-doctor` checks
  the signing key, allowed_signers and GitHub registration.
