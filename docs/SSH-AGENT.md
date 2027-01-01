<!--
@file        docs/SSH-AGENT.md
@description Single-agent SSH model, key loading TTL and Linux fallback.
@author      ca971
@license     MIT
@since       2026-12-20
@see         home/dot_config/zsh/dot_zprofile, docs/GIT-CONFIG.md
-->

# SSH agent model

## One canonical agent

On macOS the per-user launchd service `com.openssh.ssh-agent` is the only
canonical agent. The socket path is assigned per boot and is normally in the
login environment as `SSH_AUTH_SOCK`. If a login shell has lost the variable,
`~/.config/zsh/.zprofile` recovers it with `launchctl getenv SSH_AUTH_SOCK`; it
**never** starts `ssh-agent -s` on Darwin.

The oh-my-zsh `ssh-agent` snippet is no longer loaded: it had its own
`~/.ssh/environment-$SHORT_HOST` cache and could start a second agent while
the launchd agent was already available.

On Linux (where launchd does not exist), `zprofile` keeps a shell fallback:
it validates the saved socket with `zsh/net/socket`, otherwise starts
`ssh-agent -s -t 8h` and writes `~/.local/state/ssh/agent-env` with mode 0600.

Do not start a foreground `ssh-agent -s` on macOS outside tests or a disposable
subshell. The socket and agent owned by launchd must not be killed.

## Loading the signing key with a TTL

The signing key is passphrase-protected and is not kept permanently in the
agent. Load or refresh it with:

```sh
git signing-load                 # default TTL 8h
git signing-load --ttl 2h
git signing-load --reload        # remove then reload, applying a fresh TTL
git signing-doctor --agent       # socket, process count, loaded identities
```

`git signing-load` reads `user.signingkey`, uses `ssh-add -t` and passes the
passphrase from the macOS login Keychain service `dotfiles.git-signing` via a
temporary `SSH_ASKPASS` helper. The passphrase is never placed on a command
line. On non-macOS systems it falls back to ssh-add's terminal prompt.
`GIT_SIGNING_ASKPASS` can point at an alternative askpass program; the Bats
tests use it with a disposable key and agent.

Authentication uses the YubiKey `sk-` keys directly (PIN FIDO2 + touch) and
they are never loaded into the Apple ssh-agent (`AddKeysToAgent no`). Keep
`IdentitiesOnly yes` and `ForwardAgent no`; the agent should hold only the
identities needed now.

For a GitHub SSH push, activate the connection from an interactive terminal:

```sh
git-ssh-auth          # default ControlPersist=8h
git-ssh-auth 30m      # explicit OpenSSH duration
git-ssh-auth 1h30m
```

`git-ssh-auth [duration]` is a zsh helper in `tools/git.zsh`; it validates the
optional OpenSSH duration (default `8h`) and runs
`ssh -o ControlPersist=<duration> -T git@github.com`. It reports success when
GitHub returns its `successfully authenticated` banner. Enter the FIDO2 PIN
and touch the YubiKey; expect `Hi ca971! You've successfully authenticated`.
The ControlMaster socket can then be reused for the push. `ControlPersist` is
an idle timeout (not a fixed TTL); an existing master keeps its original
value, so use `ssh -O exit github.com` before recreating it with a different
duration. If an automated or non-interactive agent cannot push over SSH, it
must stop and ask the user to run `git-ssh-auth` (or an explicit duration),
then retry the push. It must not silently fall back to HTTPS/`gh`; use that
only with explicit user approval for that push. `git signing-load` is
unrelated to SSH push authentication and only loads the software
commit-signing key.

After the agent restarts (typically a reboot) or its TTL expires,
reload with `git signing-load`; this is intentional and does not ask for the
passphrase manually. The helper only loads the configured signing key. If
the Keychain item is missing, recreate it with
`security add-generic-password -U -a "$USER" -s dotfiles.git-signing -w`
(the command prompts for the passphrase).

## Verification and cleanup

```sh
git signing-doctor --agent
ssh-add -l
ps -axo pid,command | grep '[s]sh-agent'
```

`git signing-doctor --agent` checks that `SSH_AUTH_SOCK` is a live agent
socket, reports multiple agent processes or more than four loaded identities
as warnings, and verifies the configured signing key is loaded and usable.
It runs as part of `just doctor` with `--if-configured --agent`; clean-room
homes without a private identity skip it.

Only one `ssh-agent` should be running on macOS, owned by
`com.openssh.ssh-agent`. Old `ssh-agent -s` processes, their sockets under
`~/.ssh/agent/`, `~/.ssh/environment-*` and
`~/.local/state/ssh/agent-env` are obsolete. Never kill the launchd agent:
check its PID first with
`launchctl print "gui/$(id -u)/com.openssh.ssh-agent"`.

The Bats tests start a disposable agent with a short `/tmp` socket and kill it
in teardown, including when an assertion fails.
