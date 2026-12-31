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
