<!--
@file        docs/UPDATE-REVIEW.md
@description Weekly update-review signal and the manual update procedure.
@author      ca971
@license     MIT
@since       2026-12-24
@see         docs/PLATFORMS.md, docs/SCORECARD.md
-->

# Update review

The dotfiles pin what they can — `mise.lock`, `uv-tools.txt`, the generated
manifests, action commit SHAs and container digests. A few layers are
platform-managed and drift on their own: Homebrew formulae/casks, Mac App Store
apps and VS Code extensions.

## Weekly signal

[`update-review.yml`](../.github/workflows/update-review.yml) runs every
Monday: an Ubuntu job reports outdated mise tools, and a macOS job runs
`just drift`, `just versions-age` and `just platform-lock-check` for the
platform-managed Homebrew/MAS/VS Code layers. Both write to the workflow step
summary and are informational (the platform lock check is skipped for layers
whose tool is unavailable on the runner).

## Manual review

```sh
just drift      # outdated Homebrew/mise tools + installed VS Code versions
just outdated   # mise outdated for the repository toolchain
just versions-diff   # compare installed versions to the reference snapshot
just versions-snapshot   # refresh manifests/versions.snapshot.txt
just platform-lock       # refresh manifests/platform-lock.json (per platform)
just platform-lock-check # compare live packages to the platform lockfile
just apps-import-mas     # preview installed MAS apps missing from the source
just apps-import-mas --yes # add them (workstation tag) then run just generate
```

`manifests/versions.snapshot.txt` is the human-readable snapshot of the
platform-managed layers (Homebrew formulae/casks, Mac App Store apps and VS
Code extensions). `manifests/platform-lock.json` is the structured per-platform
lockfile derived from it (`homebrew_formulae`, `homebrew_casks`, `mas_apps`,
`vscode_extensions`). `just versions-diff` and `just platform-lock-check`
show what changed since the review; refresh both after an update review.
Amphetamine (`937984704`) is tracked in the workstation MAS source and the
import helper can discover future `mas install` apps; review the additions
before committing. `renovate.json` is an optional alternative to Dependabot (the repository uses
`dependabot.yml` by default): install the Renovate app and it picks up the
configuration as-is (weekly schedule, dependency dashboard).

Supply-chain verification is already enabled in the mise config:
`github_attestations = true`, `aqua.github_attestations = true` and
`node.verify = true`; the lockfile records `provenance` per platform
(`github-attestations`, `cosign`).

The `Mise lock bump` workflow (weekly, Monday 07:00 UTC) runs `mise lock --bump`
and opens a `chore/mise-lock-bump` pull request when `mise.lock` changed.

`just versions-age` reports the snapshot date and age; `just doctor` warns
when it is older than 30 days.

To take an update:

1. `mise lock --bump` (or edit the pin) and `just generate` if definitions
   changed.
2. `just check`, `just lock-check`, `just doctor`.
3. Open a PR — the clean-room workflows validate the result.

`just drift` is read-only and can be run at any time; it never changes a file.

## What is pinned and what is not

| Layer | Pin |
| --- | --- |
| mise tools | `mise.lock` (linux/macos/windows platforms) |
| uv tools | `manifests/uv-tools.txt` (pinned versions) + `uv.lock` (resolved graph, checked by `just lock-check`) |
| bun global tools | `manifests/bun/package.json` + `manifests/bun/bun.lock` |
| System packages | generated manifests (reviewed source) |
| GitHub Actions | commit SHAs |
| Container images | digests |
| Homebrew / Mac App Store / VS Code | platform-managed, reported by `just drift` |

## DeepSeek Harness (DSH) updates

DSH has **two independent update surfaces**. Check both before a release:

- the **Desktop app** (`/Applications/DeepSeek Harness.app`), which ships its
  own bundled runtime and owns the reserved `~/.dsh/profiles/desktop` profile;
- the **`dsh` CLI** installed by mise (`npm:@deepseek-ai/dsh`), used by
  `dsh web`, `dsh tui` and headless commands.

```sh
dsh --version
mise ls dsh
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' \
  '/Applications/DeepSeek Harness.app/Contents/Info.plist'
npm view @deepseek-ai/dsh dist-tags --json
npm view @deepseek-ai/dsh versions --json | tail -20
gh release list -R deepseek-ai/deepseek-harness --limit 10
```

The npm `latest`/`next` tag is not always a stable release: at the time of
writing `0.4.0` is not published, the latest published version is
`0.4.0-rc.2` (also the Desktop version), and `0.4.1-alpha.1` is an alpha.
Do not use `mise lock --bump dsh` with `version = "latest"` and
`prerelease = true`: it selects the highest prerelease, which can be an
alpha. Keep an exact pin in `home/dot_config/mise/conf.d/20-tools.toml`:

```toml
dsh = "0.4.0-rc.2"  # update explicitly when a newer release is published
```

### Updating the CLI through mise

Run this from the dotfiles repository on a feature branch, with a clean
worktree and a fresh backup (`just backup-ai`) before a major DSH upgrade:

```sh
cd ~/dev/src/github.com/ca971/dotfiles
git switch main && git pull --ff-only
git switch -c chore/dsh-<new-version>

# 1. Choose the exact version after checking npm/GitHub above.
#    Edit home/dot_config/mise/conf.d/20-tools.toml:
#      dsh = "<new-version>"

# 2. Resolve the global lockfile from the repository config.
MISE_CONFIG_DIR="$PWD/home/dot_config/mise" mise lock --global dsh

# 3. Deploy the config and lockfile together.
sh scripts/run-chezmoi.sh --source . apply --exclude encrypted

# 4. Install exactly the locked version and verify the active shim.
mise install --locked --force dsh
dsh --version
mise ls dsh
```

`mise lock --global dsh` updates `home/dot_config/mise/mise.lock` and the
per-version sidecar `home/dot_config/mise/locks/dsh/<version>/` (the old
sidecar is pruned). Commit the pin, lockfile and sidecar together. If
`mise install --locked` says `dsh@latest is not in the lockfile`, the
configured request no longer matches the lock specifier: pin the exact
version in `20-tools.toml`, re-run `mise lock --global dsh`, deploy and
install again.

Then validate and deliver through the normal flow:

```sh
just generate --check
just lock-check
just check
# Optional when the age identity is unlocked:
DOTFILES_SKIP_ENCRYPTED=1 just doctor
git add home/dot_config/mise/conf.d/20-tools.toml \
  home/dot_config/mise/mise.lock home/dot_config/mise/locks/dsh
git commit -m "chore: update dsh to <new-version>"
git push -u origin chore/dsh-<new-version>
gh pr create --base main --head chore/dsh-<new-version> --fill
gh pr checks <number> --watch --interval 30
gh pr merge <number> --merge --delete-branch
git switch main && git pull --ff-only
git status --short --branch
```

If `git pull` fails because the YubiKey is unavailable, use the short-lived
`gh` token over HTTPS without changing the stored remote:

```sh
git -c credential.helper= -c 'credential.helper=!gh auth git-credential' \
  pull https://github.com/ca971/dotfiles.git main --ff-only
```

For pushes, do not use this HTTPS fallback silently: ask the user to activate
SSH with `git-ssh-auth` (default `8h`; optional OpenSSH duration such as
`git-ssh-auth 12h`; FIDO2 PIN + touch), then retry `git push`.
Use the HTTPS push fallback only when the user explicitly approves it.

### Updating DSH Desktop

Update the Desktop application through its own updater/installer and confirm
the version with the `PlistBuddy` command above. The Electron app bundles its
own DSH runtime, so updating the app does not update the mise-managed `dsh`
CLI (and vice versa). Keep the two versions aligned where possible; never run
`dsh --profile desktop` from a shell — the `desktop` profile is reserved for
the Electron application.

After a Desktop update, reopen a session and check that the `dotfiles`
workspace still points to `/Users/ca/dev/src/github.com/ca971/dotfiles`.
Profile settings and model providers live in
`~/.dsh/profiles/desktop/cordis.patch.yml` and are included in `just
backup-ai` (the `ai-config` dataset), not in Git.

### Web and TUI profiles

`dsh web` uses `~/.dsh/profiles/web`; `dsh tui` uses
`~/.dsh/profiles/dsh-tui` and its third-party bundle. Both share
`~/.dsh/sessions`, `~/.dsh/storages` and credentials with Desktop, but have
separate `cordis.patch.yml` provider settings. Do not run Desktop and
`dsh web`/`dsh tui` against the same `~/.dsh` simultaneously.

The TUI bundle has its own compatibility range and can lag a DSH release:

```sh
# Check compatibility without starting the interactive TUI:
dsh --profile dsh-tui --dump-config 2>&1 | grep -i incompatible

# Update the TUI bundle in the profile (choose a version that lists the
# current DSH runtime in its peer requirements):
dsh plugin --profile dsh-tui add @deepseek-harness-tui/dsh-tui@<version>
dsh plugin --profile dsh-tui install
```

Remove or update any profile plugin reported as incompatible, then verify
`dsh --profile dsh-tui --dump-config` no longer reports a skipped bundle.
The TUI profile's workspace must point to the canonical dotfiles checkout and
its Ollama/other providers are configured in
`~/.dsh/profiles/dsh-tui/cordis.patch.yml`. After any DSH update, test at
least one tool-using session; a model that emits raw JSON tool calls as text
(for example Qwen2.5 Coder via Ollama) is a model/tool-calling limitation,
not a DSH installation failure.
