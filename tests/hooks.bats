#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/hooks.bats
# @description Bats regressions for managed Git hook index/ref correctness.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         home/dot_config/git/hooks/, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-hooks.XXXXXX")

  # Never touch the operator's real HOME or Git configuration.
  export HOME="$tmp/home"
  export XDG_CONFIG_HOME="$HOME/.config"
  export XDG_DATA_HOME="$HOME/.local/share"
  export XDG_CACHE_HOME="$HOME/.cache"
  export XDG_STATE_HOME="$HOME/.local/state"
  mkdir -p "$HOME"
  export GIT_CONFIG_GLOBAL="$tmp/gitconfig"
  : > "$GIT_CONFIG_GLOBAL"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME="Hook Test"
  export GIT_AUTHOR_EMAIL="hook-test@example.invalid"
  export GIT_COMMITTER_NAME="Hook Test"
  export GIT_COMMITTER_EMAIL="hook-test@example.invalid"
  export GIT_TERMINAL_PROMPT=0
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
  unset SKIP_HOOKS GITHOOKS_SKIP SKIP_COMMIT_MSG SKIP_PRE_COMMIT SKIP_PRE_PUSH SKIP_POST_MERGE
  unset GITHOOKS_ALLOW_PROTECTED_PUSH
  unset GITHOOKS_PRE_COMMIT_ENABLE GITHOOKS_PRE_COMMIT_DISABLE
  unset GITHOOKS_PRE_COMMIT_MAX_FILE_SIZE GITHOOKS_PRE_COMMIT_TRAILING_WS_BLOCK
  unset GITHOOKS_PRE_COMMIT_DEBUG_MARKERS_BLOCK

  hooks_dir="$tmp/hooks"
  mkdir -p "$hooks_dir"
  cp "$BATS_TEST_DIRNAME/../home/dot_config/git/hooks/executable_pre-commit" "$hooks_dir/pre-commit"
  cp "$BATS_TEST_DIRNAME/../home/dot_config/git/hooks/executable_pre-push" "$hooks_dir/pre-push"
  cp "$BATS_TEST_DIRNAME/../home/dot_config/git/hooks/executable_post-merge" "$hooks_dir/post-merge"
  cp "$BATS_TEST_DIRNAME/../home/dot_config/git/hooks/executable_commit-msg" "$hooks_dir/commit-msg"
  cp "$BATS_TEST_DIRNAME/../home/dot_config/git/hooks/_lib.sh" "$hooks_dir/_lib.sh"
  chmod +x "$hooks_dir/pre-commit" "$hooks_dir/pre-push" "$hooks_dir/post-merge" "$hooks_dir/commit-msg"

  work="$tmp/repo"
  git init -q -b work "$work"
  git -C "$work" config core.hooksPath "$hooks_dir"
  git -C "$work" config user.name "Hook Test"
  git -C "$work" config user.email "hook-test@example.invalid"
  git -C "$work" config commit.gpgsign false
  cd "$work"
}

teardown() {
  rm -rf "$tmp"
}

base_commit() {
  printf 'base\n' > baseline.txt
  git add baseline.txt
  git commit -q --no-verify -m base
}

enable_only() {
  printf '[pre-commit]\nenable = %s\n' "$1" > .githooks.conf
}

init_remote() {
  git init -q --bare "$tmp/remote.git"
  git remote add origin "$tmp/remote.git"
}

# Fake Lua tools so the pre-push tests are independent of installed linters.
# luajit fails only on blobs containing SYNTAX_ERROR.
install_lua_stubs() {
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/luajit" <<'STUB'
#!/bin/bash
for arg in "$@"; do
  case "$arg" in
    -*) ;;
    *) if [ -f "$arg" ] && grep -q 'SYNTAX_ERROR' "$arg"; then exit 1; fi ;;
  esac
done
exit 0
STUB
  printf '%s\n' '#!/bin/bash' 'exit 0' > "$tmp/bin/stylua"
  chmod +x "$tmp/bin/luajit" "$tmp/bin/stylua"
  export PATH="$tmp/bin:$PATH"
}

init_remote_with_lua() {
  init_remote
  install_lua_stubs
  printf 'local x = 1\n' > ok.lua
  git add ok.lua
  git commit -q --no-verify -m base
  git push -q origin work
}

# Run a command in a new session with no controlling terminal, so /dev/tty
# cannot be opened even when the test runner itself has a terminal.
run_without_tty() {
  run python3 -c 'import os,sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' "$@"
}

@test "pre-commit does not evaluate a staged filename and cleans up its index export" {
  enable_only json-syntax
  name='x$(touch PWNED).json'
  printf '{"ok": true}\n' > "$name"
  git add -- "$name"
  mkdir -p "$tmp/hooktmp"
  run env TMPDIR="$tmp/hooktmp" git commit -q -m "test: hostile staged filename"
  [ "$status" -eq 0 ]
  [[ "$output" == *"All pre-commit checks passed"* ]]
  [ ! -e PWNED ]
  run find "$tmp/hooktmp" -name 'dotfiles-pre-commit.*' -print
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "pre-commit keeps blocking a secret even when the line mentions pattern" {
  base_commit
  printf '%s\n' 'cGFzc3dvcmQgPSAiaHVudGVyMi1yZWFsLXNlY3JldCIgIyBwYXR0ZXJuCg==' | base64 -d > secret.txt
  git add secret.txt
  run git commit -q -m "test: secret with a misleading comment"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Possible credentials detected"* ]]
}

@test "pre-commit allows GitHub Actions secret expressions" {
  base_commit
  enable_only json-syntax
  mkdir -p .github/workflows
  cat > .github/workflows/ci.yml <<'YAML'
env:
  GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
YAML
  git add .github/workflows/ci.yml
  run git commit -q -m "test: workflow token reference"
  [ "$status" -eq 0 ]
  [[ "$output" != *"Possible credentials detected"* ]]
}

@test "pre-commit rejects a staged invalid JSON blob when the worktree file is valid" {
  base_commit
  enable_only json-syntax
  printf '{invalid\n' > data.json
  git add data.json
  printf '{"ok": true}\n' > data.json
  run git commit -q -m "test: invalid staged json"
  [ "$status" -ne 0 ]
  [[ "$output" == *"JSON syntax errors"* ]]
  [[ "$output" == *"data.json"* ]]
}

@test "pre-commit accepts a staged valid JSON blob when the worktree file is invalid" {
  base_commit
  enable_only json-syntax
  printf '{"ok": true}\n' > data.json
  git add data.json
  printf '{invalid\n' > data.json
  run git commit -q -m "test: valid staged json"
  [ "$status" -eq 0 ]
  run git show HEAD:data.json
  [ "$status" -eq 0 ]
  [ "$output" = '{"ok": true}' ]
}

@test "pre-commit compiles the staged Python blob, not the worktree file" {
  base_commit
  enable_only python-syntax
  printf 'def broken(\n' > script.py
  git add script.py
  printf 'value = 1\n' > script.py
  run git commit -q -m "test: invalid staged python"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Python syntax errors"* ]]
  [[ "$output" == *"script.py"* ]]
}

@test "pre-commit measures the staged blob size, not the worktree size" {
  base_commit
  printf '[pre-commit]\nmax_file_size = 16\n' > .githooks.conf
  printf 'this staged blob is definitely larger than sixteen bytes\n' > big.txt
  git add big.txt
  printf 'small\n' > big.txt
  run git commit -q -m "test: large staged blob"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Large files"* ]]
  [[ "$output" == *"big.txt"* ]]
}

@test "pre-commit runs ShellCheck against the staged blob" {
  base_commit
  enable_only shellcheck
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/shellcheck" <<'STUB'
#!/bin/bash
for arg in "$@"; do last="$arg"; done
if [ -f "$last" ] && grep -q 'SHELLCHECK_BAD' "$last"; then
  echo "$last: warning: fake ShellCheck finding" >&2
  exit 1
fi
exit 0
STUB
  chmod +x "$tmp/bin/shellcheck"
  export PATH="$tmp/bin:$PATH"

  printf '#!/bin/bash\n# SHELLCHECK_BAD\necho hi\n' > script.sh
  git add script.sh
  printf '#!/bin/bash\necho hi\n' > script.sh
  run git commit -q -m "test: staged shellcheck finding"
  [ "$status" -eq 0 ]
  [[ "$output" == *"ShellCheck warnings"* ]]
  [[ "$output" == *"script.sh"* ]]
}

@test "pre-commit runs the formatter against the staged blob" {
  base_commit
  enable_only ruff
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/ruff" <<'STUB'
#!/bin/bash
for arg in "$@"; do last="$arg"; done
if [ -f "$last" ] && grep -q 'UNFORMATTED' "$last"; then
  echo "Would reformat: $last" >&2
  exit 1
fi
exit 0
STUB
  chmod +x "$tmp/bin/ruff"
  export PATH="$tmp/bin:$PATH"

  printf 'UNFORMATTED = 1\n' > module.py
  git add module.py
  printf 'formatted = 1\n' > module.py
  run git commit -q -m "test: staged unformatted python"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Ruff format issues"* ]]
  [[ "$output" == *"module.py"* ]]
}

@test "pre-push validates Lua at the pushed local_sha, not HEAD or the worktree" {
  init_remote_with_lua
  git checkout -q -b feat
  printf 'SYNTAX_ERROR (\n' > bad.lua
  git add bad.lua
  git commit -q --no-verify -m "bad lua on feat"
  git checkout -q work
  printf 'local x = 1\n' > ok.lua
  run git push origin feat
  [ "$status" -ne 0 ]
  [[ "$output" == *"Lua syntax"* ]]
  [[ "$output" == *"bad.lua"* ]]
}

@test "pre-push ignores invalid Lua that only exists in the worktree" {
  init_remote_with_lua
  printf 'local x = 2\n' > ok.lua
  git add ok.lua
  git commit -q --no-verify -m "good lua"
  printf 'SYNTAX_ERROR (\n' > ok.lua
  run git push origin work
  [ "$status" -eq 0 ]
  [[ "$output" != *"✗ Lua syntax"* ]]
}

@test "pre-push blocks a fixup commit found in the pushed refs" {
  init_remote_with_lua
  printf 'local x = 2\n' > ok.lua
  git add ok.lua
  git commit -q --no-verify -m "fixup! base"
  run git push origin work
  [ "$status" -ne 0 ]
  [[ "$output" == *"WIP/fixup commits found"* ]]
}

@test "pre-push validates a pushed tag from the tag's tree, not the worktree" {
  init_remote
  install_lua_stubs
  mkdir -p lua/core
  cat > lua/core/version.lua <<'LUA'
local M = {
  major = 1,
  minor = 2,
  patch = 3,
}
return M
LUA
  printf '# Changelog\n\n## [1.2.3]\n' > CHANGELOG.md
  git add lua/core/version.lua CHANGELOG.md
  git commit -q --no-verify -m "release 1.2.3"
  git tag -a v1.2.3 -m release
  cat > lua/core/version.lua <<'LUA'
local M = {
  major = 9,
  minor = 9,
  patch = 9,
}
return M
LUA
  run git push origin v1.2.3
  [ "$status" -eq 0 ]
  [[ "$output" == *"Tag v1.2.3 matches lua/core/version.lua (1.2.3)"* ]]
  [[ "$output" == *"CHANGELOG.md contains [1.2.3]"* ]]
}

@test "pre-push tag checks skip absent version and changelog files" {
  init_remote
  printf '[pre-commit]\nskip = true\n' > .githooks.conf
  printf 'hello\n' > README.md
  git add README.md
  git commit -q --no-verify -m "test: tag without release files"
  git tag v1.0.0
  run git push origin v1.0.0
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipping version check"* ]]
  [[ "$output" == *"skipping changelog check"* ]]
  [[ "$output" != *"version.lua not found — cannot verify tag consistency"* ]]
  [[ "$output" != *"⚠ CHANGELOG.md not found"* ]]
}

@test "pre-push protects the pushed remote branch, not the checked-out branch" {
  init_remote
  install_lua_stubs
  printf 'local x = 1\n' > ok.lua
  git add ok.lua
  git commit -q --no-verify -m base
  run_without_tty git push origin work:main
  [ "$status" -ne 0 ]
  [[ "$output" == *"protected branch:"* ]]
  [[ "$output" == *"main"* ]]
  [[ "$output" == *"no TTY is available"* ]]
  [[ "$output" == *"push rejected"* ]]
  ! git ls-remote --exit-code --heads origin main > /dev/null 2>&1
}

@test "pre-push allows other branches and an explicit non-interactive protected push" {
  init_remote
  install_lua_stubs
  printf 'local x = 1\n' > ok.lua
  git add ok.lua
  git commit -q --no-verify -m base
  run_without_tty git push origin work
  [ "$status" -eq 0 ]
  run env GITHOOKS_ALLOW_PROTECTED_PUSH=1 python3 -c \
    'import os,sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' \
    git push origin work:main
  [ "$status" -eq 0 ]
  [[ "$output" == *"GITHOOKS_ALLOW_PROTECTED_PUSH=1"* ]]
}

@test "post-merge summary runs without Bash 4 associative arrays" {
  ! grep -Eq 'declare[[:space:]]+-A|local[[:space:]]+-A|typeset[[:space:]]+-A|readarray|mapfile' \
    "$BATS_TEST_DIRNAME/../home/dot_config/git/hooks/executable_post-merge"

  base_commit
  git checkout -q -b feature
  mkdir -p src docs .github/workflows
  printf 'one\n' > src/one.py
  printf 'two\n' > src/two.py
  printf 'guide\n' > docs/guide.md
  printf '{"lockfileVersion": 3}\n' > package-lock.json
  printf '# lock\n' > Cargo.lock
  printf 'name: CI\n' > .github/workflows/ci.yml
  printf 'name: release\n' > .github/workflows/release.yml
  git add src docs package-lock.json Cargo.lock .github
  git commit -q --no-verify -m feature

  git checkout -q work
  run git merge --no-edit feature
  [ "$status" -eq 0 ]
  [[ "$output" == *"Post-merge summary"* ]]
  [[ "$output" == *"By area:"* ]]
  [[ "$output" == *"package-lock.json"* ]]
  [[ "$output" == *"GitHub Actions workflow changed"* ]]
  [[ "$output" == *"new file(s)"* ]]
  [[ "$output" == *"Recommended actions"* ]]
  [ "$(grep -cF 'CI pipeline updated' <<< "$output")" -eq 1 ]
  [[ "$output" != *"invalid option"* ]]
  [[ "$output" != *"syntax error"* ]]
  [[ "$output" != *"bad array subscript"* ]]
}

@test "commit-msg accepts conventional commits and skips generated messages" {
  printf 'feat(parser): support quoted fields\n' > "$tmp/good-msg"
  run "$hooks_dir/commit-msg" "$tmp/good-msg"
  [ "$status" -eq 0 ]

  printf 'updated the docs\n' > "$tmp/bad-msg"
  run "$hooks_dir/commit-msg" "$tmp/bad-msg"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Invalid commit message format"* ]]

  printf 'fixup! feat(parser): support quoted fields\n' > "$tmp/fixup-msg"
  run "$hooks_dir/commit-msg" "$tmp/fixup-msg"
  [ "$status" -eq 0 ]

  printf 'Merge branch main into work\n' > "$tmp/merge-msg"
  run "$hooks_dir/commit-msg" "$tmp/merge-msg"
  [ "$status" -eq 0 ]
}

@test "githooks_config trims values, accepts comma spaces and env overrides" {
  cat > .githooks.conf <<'CONF'
[pre-commit]
max_file_size = 42  # bytes
enable = shellcheck, json-syntax
[global]
strict = true
CONF

  lib="$BATS_TEST_DIRNAME/../home/dot_config/git/hooks/_lib.sh"
  run bash -c '
    source "$1" || exit 1
    githooks_config pre-commit max_file_size 99
    githooks_config pre-commit absent default
    if is_checker_enabled pre-commit json-syntax; then echo json-enabled; fi
    if githooks_strict_mode pre-commit; then echo strict-on; fi
  ' _ "$lib"
  [ "$status" -eq 0 ]
  [[ "$output" == *"42"* ]]
  [[ "$output" == *"default"* ]]
  [[ "$output" == *"json-enabled"* ]]
  [[ "$output" == *"strict-on"* ]]

  run env GITHOOKS_PRE_COMMIT_MAX_FILE_SIZE=7 bash -c '
    source "$1" || exit 1
    githooks_config pre-commit max_file_size 99
  ' _ "$lib"
  [ "$status" -eq 0 ]
  [ "$output" = "7" ]
}

@test "pre-commit reports missing tools and escalates in strict mode" {
  printf '#!/bin/bash\necho hello\n' > script.sh
  git add script.sh
  printf '[pre-commit]\nenable = shellcheck\n' > .githooks.conf

  run env GITHOOKS_MISSING_TOOLS=shellcheck git hook run pre-commit
  [ "$status" -eq 0 ]
  [[ "$output" == *"shellcheck: shellcheck not installed"* ]]
  [[ "$output" == *"1 skipped"* ]]

  printf '[pre-commit]\nenable = shellcheck\nstrict = true\n' > .githooks.conf
  run env GITHOOKS_MISSING_TOOLS=shellcheck git hook run pre-commit
  [ "$status" -ne 0 ]
  [[ "$output" == *"Missing tool for shellcheck: shellcheck"* ]]
}

@test "pre-push revalidates non-Lua checks on the pushed snapshot" {
  init_remote
  enable_only ruff
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/ruff" <<'STUB'
#!/bin/bash
for arg in "$@"; do last="$arg"; done
if [ -f "$last" ] && grep -q 'UNFORMATTED' "$last"; then
  echo "Would reformat: $last" >&2
  exit 1
fi
exit 0
STUB
  chmod +x "$tmp/bin/ruff"
  export PATH="$tmp/bin:$PATH"

  base_commit
  git push -q origin work
  printf 'UNFORMATTED = 1\n' > module.py
  git add module.py
  git commit -q --no-verify -m "test: bad python"
  printf 'formatted = 1\n' > module.py
  run git push origin work
  [ "$status" -ne 0 ]
  [[ "$output" == *"Ruff format issues"* ]]
  [[ "$output" == *"module.py"* ]]
  [[ "$output" == *"Pre-commit revalidation failed"* ]]
  [ "$(git worktree list --porcelain | grep -c '^worktree ')" -eq 1 ]
}

@test "pre-push respects SKIP_PRE_PUSH and .githooks.conf" {
  init_remote
  printf 'local x = 1\n' > ok.lua
  git add ok.lua
  git commit -q --no-verify -m "test: initial"

  run env SKIP_PRE_PUSH=1 git push origin work
  [ "$status" -eq 0 ]
  [[ "$output" == *"pre-push hook skipped"* ]]

  printf '[pre-push]\nskip = true\n' > .githooks.conf
  printf 'local x = 2\n' > ok.lua
  git add ok.lua
  git commit -q --no-verify -m "test: second"
  run git push origin work
  [ "$status" -eq 0 ]
  [[ "$output" == *"hook skipped (.githooks.conf)"* ]]
}

@test "pre-push can require signed commits" {
  init_remote_with_lua
  printf '[pre-push]\nverify_signatures = true\n' > .githooks.conf
  printf 'local x = 2\n' > ok.lua
  git add ok.lua
  git commit -q --no-verify -m "test: unsigned"
  run git push origin work
  [ "$status" -ne 0 ]
  [[ "$output" == *"Unsigned or invalid commits:"* ]]
  [[ "$output" == *"signature status: N"* ]]
}

@test "pre-commit runs gitleaks on staged content" {
  base_commit
  enable_only gitleaks
  mkdir -p "$tmp/bin"
  export GITLEAKS_LOG="$tmp/gitleaks-args.log"
  cat > "$tmp/bin/gitleaks" <<'STUB'
#!/bin/bash
printf '%s\n' "$*" >> "$GITLEAKS_LOG"
if [ "${1:-}" = "version" ]; then echo "9.9.9"; exit 0; fi
if [ -n "${GITLEAKS_FAIL:-}" ]; then echo "leaks found: 1" >&2; exit 1; fi
exit 0
STUB
  chmod +x "$tmp/bin/gitleaks"
  export PATH="$tmp/bin:$PATH"

  printf 'safe\n' > safe.txt
  git add safe.txt
  run env GITLEAKS_FAIL=1 git commit -q -m "test: gitleaks finding"
  [ "$status" -ne 0 ]
  [[ "$output" == *"gitleaks found staged secrets"* ]]
  grep -q -- '--staged' "$GITLEAKS_LOG"
  grep -qx 'version' "$GITLEAKS_LOG"

  run env -u GITLEAKS_FAIL git commit -q -m "test: gitleaks clean"
  [ "$status" -eq 0 ]
  [[ "$output" == *"gitleaks — staged scan"* ]]
}

@test "pre-commit enforces checker timeouts" {
  base_commit
  cat > .githooks.conf <<'CONF'
[pre-commit]
enable = stylua
timeout_seconds = 1
CONF
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/stylua" <<'STUB'
#!/bin/bash
exec sleep 5
STUB
  chmod +x "$tmp/bin/stylua"
  export PATH="$tmp/bin:$PATH"
  printf 'local value = 1\n' > slow.lua
  git add slow.lua
  run git commit -q -m "test: slow checker"
  [ "$status" -ne 0 ]
  [[ "$output" == *"timed out after 1s: stylua"* ]]
}

@test "pre-commit stylua failure explains the re-stage step" {
  base_commit
  enable_only stylua
  mkdir -p "$tmp/bin"
  printf '%s\n' '#!/bin/bash' 'exit 1' > "$tmp/bin/stylua"
  chmod +x "$tmp/bin/stylua"
  export PATH="$tmp/bin:$PATH"
  printf 'local value = 1\n' > format-me.lua
  git add format-me.lua .githooks.conf
  run git commit -q -m "test: stylua re-stage hint"
  [ "$status" -ne 0 ]
  [[ "$output" == *"StyLua formatting issues:"* ]]
  [[ "$output" == *"xargs -0 stylua"* ]]
  [[ "$output" == *"Then re-stage"* ]]
  [[ "$output" == *"staged snapshot"* ]]
}

@test "pre-commit checks the extended formatter coverage for staged files" {
  base_commit
  enable_only "prettier,clang-format,shfmt,fish-indent"
  mkdir -p "$tmp/bin"
  for formatter in prettier clang-format shfmt fish_indent; do
    cat > "$tmp/bin/$formatter" <<'STUB'
#!/bin/bash
printf '%s %s\n' "$(basename "$0")" "$*" >> "$FORMAT_LOG"
exit 1
STUB
    chmod +x "$tmp/bin/$formatter"
  done
  export PATH="$tmp/bin:$PATH"
  export FORMAT_LOG="$tmp/formatter-calls.log"
  printf 'body { color: red; }\n' > style.css
  printf 'int main(){return 0;}\n' > main.c
  printf 'echo shared\n' > script.sh
  printf 'echo zsh\n' > script.zsh
  printf 'echo fish\n' > script.fish
  git add style.css main.c script.sh script.zsh script.fish .githooks.conf
  run git commit -q -m "test: extended formatter coverage"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Prettier formatting issues:"* ]]
  [[ "$output" == *"clang-format formatting issues:"* ]]
  [[ "$output" == *"shfmt formatting issues:"* ]]
  [[ "$output" == *"fish_indent formatting issues:"* ]]
  [[ "$output" == *"Fix: clang-format -i <file>"* ]]
  [[ "$output" == *"Fix: shfmt -w <file>"* ]]
  [[ "$output" == *"Fix: fish_indent --write <file>"* ]]
  grep -Fq 'style.css' "$FORMAT_LOG"
  grep -Fq 'main.c' "$FORMAT_LOG"
  grep -Fq 'script.sh' "$FORMAT_LOG"
  grep -Fq 'script.fish' "$FORMAT_LOG"
  ! grep -Fq 'script.zsh' "$FORMAT_LOG"
}
