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

### Dedicated signing key

On 2026-12-20 the shared GitHub authentication key was retired from commit
signing. Authentication remains on `~/.ssh/id_github_ed25519`;
`user.signingkey` now points to the dedicated
`~/.ssh/id_signing_ed25519.pub`, which is neither referenced by the SSH
`IdentityFile` directives nor registered as a GitHub authentication key.
The dedicated private key is passphrase-protected; its passphrase is stored in
the login Keychain under the `dotfiles.git-signing` service. Load it into the
agent with `git signing-load` (default 8h TTL; `--reload` resets the TTL);
the agent is not supposed to hold it indefinitely. See
[`docs/SSH-AGENT.md`](SSH-AGENT.md).

The new key is the only key accepted for new signatures. The previous shared
key remains in `allowed_signers` only with
`namespaces="git",valid-before="20261220130000Z"` so older history stays
verifiable locally; after that cutoff it is rejected. It is still a GitHub
authentication key, and its old GitHub Signing Key registration is removed.
Existing commits remain verified on GitHub through persistent
commit-signature verification. To rotate again:
generate a new key, register the public half as a GitHub Signing Key, switch
`user.signingkey`, replace the active allowed-signers line, run
`git signing-doctor --github`, then remove the retired GitHub Signing Key
(not the authentication key).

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
there are no longer duplicate `includeIf` entries for `~/Projects` and `~/OSS`,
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
