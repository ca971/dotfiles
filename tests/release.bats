#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/release.bats
# @description Bats checks for the signed release dry-run contract.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         scripts/release.sh, docs/RELEASES.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "release dry-run validates main, clean tree, tag format and duplicates" {
  repo_dir="$tmp/release-repo"
  git init -q -b main "$repo_dir"
  git -C "$repo_dir" config user.name Tester
  git -C "$repo_dir" config user.email tester@example.invalid
  git -C "$repo_dir" config commit.gpgsign false
  git -C "$repo_dir" config tag.gpgsign false
  git -C "$repo_dir" remote add origin "$tmp/release-origin.git"
  printf 'release\n' >"$repo_dir/file.txt"
  git -C "$repo_dir" add file.txt
  git -C "$repo_dir" commit -qm "chore: initial"

  run env DOTFILES_DIR="$repo_dir" "$repo/scripts/release.sh" --dry-run --tag v1.2.3
  [ "$status" -eq 0 ]
  [[ "$output" == *"would create signed tag v1.2.3"* ]]

  run env DOTFILES_DIR="$repo_dir" "$repo/scripts/release.sh" --dry-run --tag 1.2.3
  [ "$status" -ne 0 ]
  [[ "$output" == *"invalid tag"* ]]

  printf 'dirty\n' >>"$repo_dir/file.txt"
  run env DOTFILES_DIR="$repo_dir" "$repo/scripts/release.sh" --dry-run --tag v1.2.4
  [ "$status" -ne 0 ]
  [[ "$output" == *"working tree is dirty"* ]]
  git -C "$repo_dir" checkout -- file.txt

  git -C "$repo_dir" tag v1.2.5
  run env DOTFILES_DIR="$repo_dir" "$repo/scripts/release.sh" --dry-run --tag v1.2.5
  [ "$status" -ne 0 ]
  [[ "$output" == *"tag already exists"* ]]
}

@test "release creates and pushes a signed tag and invokes gh release" {
  command -v ssh-keygen >/dev/null 2>&1 || skip "ssh-keygen is not installed"
  repo_dir="$tmp/release-repo"
  mkdir -p "$tmp/release-bin"
  git init -q -b main "$repo_dir"
  git init -q --bare -b main "$tmp/release-origin.git"
  git -C "$repo_dir" config user.name Tester
  git -C "$repo_dir" config user.email tester@example.invalid
  git -C "$repo_dir" config commit.gpgsign false
  git -C "$repo_dir" config gpg.format ssh
  git -C "$repo_dir" config tag.gpgsign true
  git -C "$repo_dir" config user.signingkey "$tmp/signing"
  ssh-keygen -q -t ed25519 -N '' -f "$tmp/signing"
  printf 'tester@example.invalid %s\n' "$(cat "$tmp/signing.pub")" >"$tmp/allowed_signers"
  git -C "$repo_dir" config gpg.ssh.allowedSignersFile "$tmp/allowed_signers"
  git -C "$repo_dir" remote add origin "$tmp/release-origin.git"
  printf 'release\n' >"$repo_dir/file.txt"
  git -C "$repo_dir" add file.txt
  git -C "$repo_dir" commit -qm "chore: initial"
  cat >"$tmp/release-bin/gh" <<'STUB'
#!/bin/sh
printf 'gh %s\n' "$*" >> "$GH_LOG"
exit 0
STUB
  chmod +x "$tmp/release-bin/gh"

  run env PATH="$tmp/release-bin:$PATH" DOTFILES_DIR="$repo_dir" \
    GH_LOG="$tmp/gh.log" "$repo/scripts/release.sh" --tag v1.2.3
  [ "$status" -eq 0 ]
  [[ "$output" == *"release: published v1.2.3"* ]]
  git -C "$repo_dir" tag -v v1.2.3 >/dev/null 2>&1
  [ -n "$(git ls-remote --tags "$tmp/release-origin.git" refs/tags/v1.2.3)" ]
  grep -q '^gh release create v1.2.3 --title v1.2.3 --generate-notes' "$tmp/gh.log"
}
