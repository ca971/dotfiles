<!--
@file        docs/GIT-CONFIG.md
@description Modular global Git configuration, identity and safety choices.
@author      ca971
@license     MIT
@since       2026-12-20
@see         home/dot_gitconfig.tmpl, docs/GIT-HOOKS.md
-->

# Git configuration

## SSH commit signing

`~/.config/git/local.gitconfig` and `~/.ssh/allowed_signers` are complementary
files, not duplicates. The first declares the private identity and the key to
use for signing (`user.name`, `user.email`, `user.signingkey`); the second is
the public trust list Git uses to verify SSH signatures for that principal.

Each active `allowed_signers` entry is restricted to the Git signature
namespace:

```text
email@example.com namespaces="git" ssh-ed25519 AAAA...
```

The restriction means the signing key cannot be accepted for other SSH
signature namespaces. After changing the identity, key or allowed signers,
run:

```sh
git signing-doctor            # local checks, also run by just doctor
git signing-doctor --github   # + GitHub Signing Key / auth-key separation
git signing-doctor --agent    # + SSH agent, loaded identity and usability
```

The doctor checks the SSH format, commit/tag signing flags, identity, public
key, private-key permissions and passphrase, and verifies that the configured
key is trusted for the configured email with `namespaces="git"`. The optional
`--github` check compares the fingerprint with the account's public signing
keys and warns if the same key is also registered for authentication. An
unconfigured identity is an error by default; `--if-configured` turns that
specific case into a skip so clean-room homes without private identity can
still run `just doctor`.

### Signing keys: two tiers

**Daily (default) — software ed25519.**
`~/.ssh/keys/id_signing_ed25519` (ssh-ed25519, `-a 100`, passphrase-protected;
the passphrase lives in the login Keychain under `dotfiles.git-signing`).
`user.signingkey` points to `~/.ssh/keys/id_signing_ed25519.pub`, registered as
a GitHub Signing Key and in `allowed_signers` (`namespaces="git"`).
`git signing-load` reads the passphrase via askpass and loads the key into the
agent for 8h (TTL); no prompt per commit.

**Root — YubiKey FIDO2 (2 keys).**
`~/.ssh/keys/id_yubikey_1.pub` (primary) and `id_yubikey_2.pub` (backup) stay in
`allowed_signers` and as GitHub Signing Keys. They sign **tags/releases** and
critical commits:

```sh
git yktag v1.2.3 -m "release v1.2.3"     # tag signed with id_yubikey_1
git ykcommit -m "fix: critical change"   # commit signed with id_yubikey_1
GIT_YUBIKEY_KEY=id_yubikey_2 git ykcommit -m "…"   # backup YubiKey (key 1 lost)
```

On macOS the Apple ssh-agent cannot sign FIDO2 keys: they are never loaded in
the agent; ssh-keygen (Homebrew, `gpg.ssh.program = ssh-keygen`) talks to the
YubiKey directly (PIN + touch, `SSH_SK_HELPER`).

YubiKeys also stay primary for the age identity (PIV) and SSH authentication.
For GitHub SSH pushes, run `git-ssh-auth` in an interactive terminal
(default `8h`; optional OpenSSH duration such as `git-ssh-auth 12h`; FIDO2
PIN + touch). If an automated agent cannot push over SSH, it must ask the user
to run that command and retry; do not silently use HTTPS/`gh`.
The previous shared key remains in `allowed_signers` only with
`namespaces="git",valid-before="20261220130000Z"` for old history.

## Modular layout

`~/.gitconfig` is now a small root that includes the private identity file and
the managed modules in `~/.config/git/config.d/`:

```text
~/.gitconfig
  ├─ ~/.config/git/local.gitconfig          private identity (age-encrypted managed source)
  ├─ config.d/10-signing.gitconfig           signing, commit/tag, integrity
  ├─ config.d/20-core.gitconfig              core, network, branch, merge
  ├─ config.d/30-ui.gitconfig                diff, delta, log, status, colors
  ├─ config.d/40-services.gitconfig          credentials and URL shortcuts
  ├─ config.d/50-maintenance.gitconfig       submodules, LFS, GC
  └─ config.d/60-aliases.gitconfig           aliases
```

The source lives in `home/dot_config/git/config.d/`. Chezmoi deploys it; edit
the source and run `just apply`, never edit `~/.config/git/config.d/` directly.
`40-services.gitconfig.tmpl` keeps the macOS-only `osxkeychain` helper guarded
by a chezmoi template.

The identity lives in `~/.config/git/local.gitconfig` (mode `0600`), deployed
from an age-encrypted chezmoi source, and is included unconditionally.
`user.useConfigOnly = true` prevents Git from
inventing an identity when that file is missing. Per-repository identity
belongs in the repository's local config (`git config --local user.email ...`);
there are no longer duplicate `includeIf` entries for `~/dev` and `~/OSS`,
and no include for the absent `work.gitconfig`.

## Policy corrections

The previous combination `pull.rebase = true` with `pull.ff = only` meant that
a diverged `git pull` aborted with “Not possible to fast-forward” instead of
rebasing. The global policy is now `pull.rebase = true` without `pull.ff =
only`; `git pull` rebases as intended. `push.default = simple` replaces
`current`, so an upstream with a different name is respected.

Other settings keep their original intent: signed commits and tags, SSH
signing, `merge.conflictstyle = zdiff3`, rerere, autosquash/autostash,
commit-graph, pruning, maintenance and the global `core.hooksPath`.

## Safer aliases

Destructive aliases now require an explicit confirmation through
`~/.local/bin/git-confirm`:

- `git hard` — `git reset --hard HEAD`;
- `git nuke` / `git nevermind` — reset + clean;
- `git clean-all` — clean + reset.

`git-confirm` prints the exact command, accepts only `y`/`yes`, and cancels
otherwise. `git wip` now requires explicit paths instead of staging the whole
working tree with `git add -A`. `git deploy` pushes the current branch instead
of hardcoding `origin main` and sleeping; `git prm` no longer forces squash;
`git gone` uses `git branch -d` rather than `-D`.

`delta.hyperlinks-file-link-format` now uses a neutral
`file://{path}#L{line}` link instead of a `vscode://` URL inconsistent with
the configured `nvim` editor.

## Diagnostics and tests

```sh
git config --show-origin --get-all include.path
git config --list --show-origin
git hard          # prompts before resetting
just check
```

`tests/git.bats` covers the include graph, policy values, the confirmation
wrapper and the alias safety checks.
