#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/release.sh
# @description Create a signed version tag and a GitHub release with generated
#              notes from a clean main branch.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         CHANGELOG.md, docs/RELEASES.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo="${DOTFILES_DIR:-$HOME/dev/src/github.com/ca971/dotfiles}"
tag=""
dry_run=0

fail() {
  printf 'release: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage: release.sh --tag vX.Y.Z [--dry-run]

  --tag TAG      signed version tag to create (required, e.g. v3.3.0)
  --dry-run      validate and print the planned tag/release; change nothing
  -h, --help     show this help

The repository must be on a clean main branch. The script creates an SSH-signed
annotated tag and pushes it over the configured SSH remote. The Release GitHub
workflow then verifies the tag signature and publishes the GitHub release.
USAGE
}

while (($#)); do
  case "$1" in
    --tag)
      [[ $# -ge 2 ]] || fail '--tag needs a value'
      tag="$2"
      shift 2
      ;;
    --dry-run)
      dry_run=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      fail "unknown argument: $1 (try --help)"
      ;;
  esac
done

[[ -n "$tag" ]] || fail 'missing --tag vX.Y.Z (try --help)'
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([-.][A-Za-z0-9._-]+)?$ ]] ||
  fail "invalid tag '$tag' (expected vX.Y.Z)"
git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || fail "not a git repository: $repo"
[[ -z "$(git -C "$repo" status --porcelain)" ]] ||
  fail 'working tree is dirty; commit or stash first'
branch="$(git -C "$repo" branch --show-current)"
[[ "$branch" = main ]] || fail "release must run on main (current: ${branch:-detached})"
if git -C "$repo" rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
  fail "tag already exists locally: $tag"
fi
if git -C "$repo" remote get-url origin >/dev/null 2>&1; then
  :
else
  fail 'no origin remote configured'
fi

sha="$(git -C "$repo" rev-parse --short HEAD)"
remote_tag=""
if ((dry_run)); then
  # Dry-run is usable offline; report a remote duplicate when it is reachable.
  remote_tag="$(git -C "$repo" ls-remote --tags origin "refs/tags/$tag" 2>/dev/null || true)"
else
  remote_tag="$(git -C "$repo" ls-remote --tags origin "refs/tags/$tag")" ||
    fail "cannot query origin tags for $tag"
fi
[[ -z "$remote_tag" ]] || fail "tag already exists on origin: $tag"

if ((dry_run)); then
  printf 'release: would create and push signed tag %s at %s; the Release workflow will publish it\n' "$tag" "$sha"
  exit 0
fi

git -C "$repo" tag -s "$tag" -m "Release $tag"
git -C "$repo" push origin "$tag"
printf 'release: signed tag %s pushed at %s; the Release workflow will verify and publish it\n' "$tag" "$sha"
