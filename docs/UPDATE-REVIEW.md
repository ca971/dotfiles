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

[`update-review.yml`](../.github/workflows/update-review.yml) runs `just drift`
every Monday on an ubuntu runner and writes the report to the workflow step
summary (outdated mise tools from the repository lockfile). The report is
informational and never fails the build.

## Manual review

```sh
just drift      # outdated Homebrew/mise tools + installed VS Code versions
just outdated   # mise outdated for the repository toolchain
just versions-diff   # compare installed versions to the reference snapshot
just versions-snapshot   # refresh manifests/versions.snapshot.txt
```

`manifests/versions.snapshot.txt` is the recorded reference of the
platform-managed layers (Homebrew formulae/casks, VS Code extensions).
`just versions-diff` shows what changed since it was taken; refresh it after
an update review. `renovate.json` is an optional alternative to Dependabot (the repository uses
`dependabot.yml` by default): install the Renovate app and it picks up the
configuration as-is (weekly schedule, dependency dashboard).

Supply-chain verification is already enabled in the mise config:
`github_attestations = true`, `aqua.github_attestations = true` and
`node.verify = true`; the lockfile records `provenance` per platform
(`github-attestations`, `cosign`).

The `Mise lock bump` workflow (weekly, Monday 07:00 UTC) runs `mise lock --bump`
and opens a `chore/mise-lock-bump` pull request when `mise.lock` changed.

`just versions-age` reports the snapshot date and age;
`just doctor` warns when it is older than 90 days.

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
