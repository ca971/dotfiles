<!--
@file        docs/AUDIT.md
@description Audit of dotfiles v3 covering security, structure, performance,
              and validation.
@author      ca971
@license     MIT
@since       2026-12-18
@see         README.md
-->

# Dotfiles v3 audit

Date: 2026-12-18
Repository: `ca971/dotfiles` (`main`, code baseline `50187b2`)
Host audit: `~/` on macOS, with deployment via mise/chezmoi
Companion inventory: [`CONFIG-INVENTORY.md`](CONFIG-INVENTORY.md)

## Status refresh — 2026-12-23

The findings below are the 2026-12-18 snapshot. After the follow-up work every
item is resolved, explicitly bounded, or a pending owner decision:

| ID | Status | Evidence |
| --- | --- | --- |
| H1 | Resolved | old SSH backup removed; active key reviewed |
| H2 | Resolved (platform-managed remainder) | Actions/containers/zinit/plugins pinned; runner images pinned to `ubuntu-24.04`/`macos-15`; `just drift`; manifests reviewed |
| H3 | Resolved | `local/` 0700, files 0600, `just audit-local` in `doctor` |
| H4 | Resolved | Bun path in `definitions/path.toml` |
| H5 | Partial, by design | unmanaged configs intentionally stay outside v3 (see CONFIG-INVENTORY) |
| H6 | Partial — owner decision pending | `just backup-ai`; inventory in [`AI-REVIEW.md`](AI-REVIEW.md) |
| M1 | Improved | profile lists aligned with mise/uv; ownership ledger |
| M2 | Resolved | zsh startup p50 ~140 ms, 150 ms budget + 20 % baseline guard |
| M3 | Resolved | history 100k, `hclean`/`hbackup` private |
| M4 | Resolved | `mktemp -d`, `hbackup` 0600, daily permission sweep |
| M5 | Addressed | inventory + `just stale-report` / `just stale-clean` ([`HYGIENE.md`](HYGIENE.md)) |
| M6 | Resolved | Perl path fix |
| L1 | Resolved | absent `work.gitconfig` include removed |
| L2 | Accepted | public repo exposes allowed-signer email/public key and app inventory; no secrets |
| L3 | Partial — out of scope | clean-room startup budgets cover the regression; WSL/ARM64 not available on hosted runners |
| L4 | Resolved | `bootstrap.sh --fast` (default `--full`) |
| L5 | Resolved | stale internal references removed |

Validation at this refresh: `just check` (205 Bats tests), `just doctor`
13/13, CI Ubuntu/macOS and the three Linux clean-rooms green.

## Scope and method

This audit covered the repository, the deployed home files that it owns, the
v1/v2 archives, the global mise toolchain, the package manifests, the shell
startup path, and the main Git/SSH/GPG security controls. It did not dump
secret values. The former `.ssh.old` archive and credential locations were
inspected by metadata only.

Measurements and checks included:

- `just check` (`56/56`), `just doctor`, and the clean-room workflows;
- `chezmoi managed` (167 managed targets, 13 managed `.config` roots);
- v2 archive comparison (29 config modules);
- current-home classification (54 unmanaged `.config` roots: 38 non-backup and
  16 backup/stale);
- shell startup timing with a non-TTY login/interactive zsh;
- permission, stale-file, plugin-pinning, and dependency-overlap checks.

## Executive summary

The v3 migration is in good shape. The main remaining risks are **old private
key material**, **a few high-value configurations that are still unmanaged**,
and **supply-chain mutability outside the mise lockfile**. Mise, Git signing,
Git hooks, SSH hardening, and the clean-room process are strong foundations.

Highest-priority items:

| ID | Severity | Area | Finding |
| --- | --- | --- | --- |
| H1 | Resolved | Secrets | Old SSH backup (`~/.ssh.old`, six private keys) removed on 2026-12-18; active RSA key remains |
| H2 | High | Supply chain | zinit, plugin refs, bootstrap source, Actions, containers, Homebrew, and VS Code extensions are unpinned |
| H3 | High | Security | `local/` files and `~/.config/git/local.gitconfig` have group/world-readable modes |
| H4 | High | Functionality | Bun PATH present in legacy `~/.zshrc` but absent from v3 zsh |
| H5 | High | Continuity | 15 v2 config modules and many current app/tool configs remain outside v3 |
| H6 | High | Privacy | AI memory/config/skills live in the v2 archive and active app dirs; backup/ownership is not defined |
| M1 | Medium | Architecture | mise profiles declare 139 names with no locked mise tool; Homebrew/mise overlap remains |
| M2 | Medium | Performance | zsh startup is ~1.26 s versus 6 ms minimal; 66 tools and 13 functions load eagerly |
| M3 | Medium | History | 1,000,000-entry history and `hclean` can create 0644 history files |
| M4 | Medium | Shell security | GPG permission sweep runs on every shell; predictable temp dir |
| M5 | Medium | Hygiene | ~90 MB of old dotfiles clones, 150+ MB of config/dev copies, and several stale top-level files |
| M6 | Resolved | Reliability | Fedora OTP build used system Perl because the bootstrap added a nonexistent Perl bin path; fixed in `50187b2` |
| L1 | Low | Reproducibility | `work.gitconfig` referenced but absent |
| L2 | Low | Privacy | Public repo exposes allowed-signer email/public key and app inventory; no secrets found |
| L3 | Low | Coverage | No WSL/ARM64 clean-room, no CI secret scan, no runtime/perf regression test |
| L4 | Low | Optimization | Bootstrap always runs package managers; no idempotence fast path |

The v2 archive comparison is developed in the companion inventory; the main
results are: 7 modules keep the same `.config` root in v3, 5 are migrated to
other v3 paths, 1 has a v3 theme replacement (starship), 1 (AI) is deferred,
and 15 remain missing.

## Remediation status (2026-12-18)

The findings below are the original audit snapshot. This later pass addressed
part of the backlog; the follow-up clean-room results are recorded below.

- **H2 (partial):** GitHub Actions are pinned to commit SHAs, clean-room
  container images to digests, zinit and its plugins to commits, Nix inputs are
  captured in `flake.lock` and the flake exposes only `devShells`, and the
  Nix installer is pinned by release version and per-platform SHA-256; the
  remote prerequisite script is verified by SHA-256. Homebrew, Mac App Store,
  VS Code and runner images remain
  platform-managed inputs; the Homebrew and mise installer payloads are not
  content-pinned.
- **H3 (addressed):** `local/` is mode `700`, its files and the local Git
  identity file are mode `600`, and `just audit-local` (also called by
  `just doctor`) fails on insecure modes.
- **L4 (addressed 2026-12-23):** `bootstrap.sh --fast` skips the prerequisite
  installer and the system-package, Flatpak, pCloud, Nix, uv and Hermes phases
  for an already-provisioned host while still running the mise toolchain and
  `chezmoi apply`; `--full` (the default) forces the package phases.
- **H2 (further reduced 2026-12-23):** CI and clean-room runner images are
  pinned (`ubuntu-24.04`, `macos-15`) instead of `-latest`; `just drift`
  reports outdated Homebrew/mise tools and installed VS Code extension
  versions. Homebrew, Mac App Store and VS Code extensions stay
  platform-managed inputs without lockfiles (brew bundle has no version
  pinning); the manifests remain the reviewed source of truth.
- **M4 (resolved 2026-12-23):** `ZSH_SECURE_TMPDIR` now comes from
  `mktemp -d` (atomic, random, 0700); `hbackup` creates its backup with
  `mktemp` and mode 0600; the SSH/GPG permission sweep runs in the background
  at most once a day (stamp in `ZSH_STATE_DIR`) instead of every shell.
  Two Bats tests cover the private temp directory and the history backup.
- **H6 (partial):** an encrypted, verified AI memory backup and restore
  procedure are documented in `docs/AI-BACKUP.md`. AI configuration remains
  outside v3: the backup covers it, but adopting the AI config into the
  dotfiles repository is a privacy decision that is still pending.
- **M1 (improved):** `docs/PACKAGE-OWNERSHIP.md` now states the canonical rule
  and a per-tool overlap ledger. Homebrew `dive` and `gdu` duplicates are
  removed; Python, Ruby, Rust and Linux tmux remain documented
  bootstrap/build exceptions. Nix exposes only devShells. Profile lists now
  contain only names supplied by mise, uv or the repository toolchain, and the
  generator rejects unknown names. Profile-aware system manifests remain
  intentionally out of scope; the later GPG verification rebuild resolves the
  GPG Suite/`gnupg` overlap by keeping only the Homebrew `gnupg` formula.
- **M2 (improved):** startup caching, lazy Docker Compose detection, a Ruby
  gem-path cache, removal of synchronous `brew --prefix` calls, background
  private-directory permission repairs and lazy loading of rare tool
  integrations reduce startup. Init output is also cached for Atuin, Starship,
  FZF, direnv, zoxide, Carapace, Colima and mise. An isolated comparison
  measured approximately 245–260 ms median versus 708 ms for the
  pre-optimization tree; `just startup` enforces a 300 ms budget. Live
  non-login `just startup` runs after `just apply` measured 233–253 ms. The
  original live 1.26 s login measurement was not repeated under identical
  conditions.
- **M3 (improved):** `hclean` now creates and verifies a private temporary file
  and has a Bats regression test. `HISTSIZE` and `SAVEHIST` are now 100,000,
  down from 1,000,000. With the current 4,299-line history file, live startup
  was effectively unchanged (244.6 ms before, 244.0 ms after). `hbackup` and
  the predictable `ZSH_SECURE_TMPDIR` still need hardening.
- **L3 (partial):** CI now runs `just security` with Trivy. The clean-room
  workflows run `just startup` with the per-shell budgets on every pull
  request (the zsh budget and the 20 % baseline guard are enforced there).
  WSL and ARM64 clean-rooms remain out of scope: GitHub-hosted runners are
  x86_64 and do not provide WSL; the Linux clean-room covers Debian, Fedora
  and Arch on x86_64 only.

**Follow-up (2026-12-19).** The three AI desktop casks were adopted or installed
via Homebrew; `brew bundle check --file=manifests/Brewfile` now passes.
`just doctor` and the full macOS clean-room enforce that check. Stale Kiri PATH
blocks were removed from the managed Bash files and local shell configuration,
and a Bats test guards against reintroduction. Clean-room reruns on 2026-12-19
passed on commit `f4768d2`.

The toolchain profiles were clarified and pruned to mise/uv/repository tools;
`scripts/generate.py` now rejects unknown profile tool names. Per-command
zinit/cache completion generators were removed in favour of Homebrew's linked
completions and Carapace, and the now-empty `tools/devbox.zsh` module was
deleted. The profile model was then reduced to three host classes
(`minimal`, `server`, `workstation`): host profiles select tagged system
package/cask sources and composable toolchain features, so system manifests
are now profile-filtered too.

## Findings

### H1 — Legacy private SSH material (archive removed)

**Resolution (2026-12-18):** The user confirmed that `~/.ssh.old` was an
obsolete backup. It was verified not to be referenced by the active SSH
configuration and was removed. The six old private keys, public keys, old
config fragments, and agent socket files are gone. The active
`~/.ssh/id_rsa` still exists and remains a review/rotation item if unused.

Before removal, `~/.ssh.old` was a 76 KB directory containing six old private keys
(`id_rsa`, `id_ecdsa`, `id_ed25519`, `id_fallback_ed25519`,
`id_github_ed25519`, `id_router_ed25519`), their public keys, an
`allowed_signers` file, old config fragments, and agent socket files. The
directory is mode 0700 and the key files are 0600, but they are plaintext
copies that are no longer managed by the new SSH config.

The active `~/.ssh` has nine private keys, including `id_rsa`. The removed
copies may have duplicated active keys or retained keys that were still
authorized elsewhere. Nothing in `.ssh.old` was in Git, which is correct.

Remaining recommendation:

1. Review the active `id_rsa`; revoke/rotate it if unused and prefer Ed25519
   for any key that is still needed.
2. Keep `.ssh` at 0700, private keys/config at 0600, and public keys at 0644.

### H2 — Unpinned supply-chain layers

Mise is the strongest layer: `mise.lock` pins 112 tools with checksums,
attestation/provenance settings, a 24-hour minimum release age, and
`locked = true`. The same is not true of the layers around it:

- `home/dot_config/zsh/generated/plugins.zsh:19-22` clones zinit from GitHub
  without a commit/ref pin. `definitions/plugins.toml` also has no refs for
  its 14 plugin entries.
- The shell issues 53 `zinit` declarations; 17 zinit plugins and 48 snippets
  are currently present under `~/.local/share/zinit`. The native definitions
  file has 10 plugin entries. Their versions are
  whatever was fetched locally.
- `install.sh` defaults to `main` (`BRANCH`), fetches the prerequisite script
  from raw `main`, and clones `main`; there is no checksum, signature, or
  release-tag pin.
- The README/clean-room one-liner executes `curl -fsSL .../main/install.sh | bash`.
- GitHub Actions use floating major tags:
  `actions/checkout@v7`, `jdx/mise-action@v5`, `actions/upload-artifact@v4`.
- Container jobs use `debian:bookworm-slim` plus `fedora:latest` and
  `archlinux:latest`; the latter two are mutable.
- `manifests/Brewfile` has 87 formulae and 57 casks but no lock/pinned
  versions. `Brewfile.vscode` has four extension IDs without versions.

Recommendation: pin Actions to full commit SHAs, pin container images to
digests, pin zinit/plugin revisions (or maintain a reviewed update process),
publish a signed/checksummed bootstrap artifact or a version tag, and consider
a Homebrew lockfile or a smaller pinned core set. Keep the mise lockfile as the
model.

### H3 — Local secret file permissions

The directory `~/dev/src/github.com/ca971/dotfiles/local` is 0700, which currently limits exposure, but
the files inside and the deployed Git identity are more permissive than they
need to be:

| File | Mode |
| --- | --- |
| `local/local.env` | 0644 |
| `local/local.zsh` | 0755 |
| `local/secrets.zsh` | 0711 |
| `local/gitconfig.local` | 0644 |
| `~/.config/git/local.gitconfig` | 0644 |

`local.env` and `secrets.zsh` are generated in a private directory but are not
configured as private files. `local.zsh` does not need execute permission.
`~/.config/git/local.gitconfig` contains the private Git identity and is
outside the 0700 local directory.

Positive controls: `.config/secrets/ai-keys.sh` is 0600, SSH public/private key
modes are correct, `.ssh` and GPG directories are 0700, and GPG config files
are 0600.

Recommendation: set `local.env`, `secrets.zsh`, `gitconfig.local`, and
`~/.config/git/local.gitconfig` to 0600; set `local.zsh` to 0600 (it is only
sourced). Enforce this in bootstrap or document that local files must be
private. Do not rely solely on the parent directory mode.

### H4 — Bun lost in zsh

The legacy top-level `~/.zshrc` is unmanaged and is no longer read because v3
sets `ZDOTDIR`. It contains these unmanaged lines:

```zsh
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
```

v3's `path.zsh` also does not add `~/.bun/bin`. This is a functional regression
for globally installed Bun commands.

Recommendation: add the Bun path/`BUN_INSTALL` to the managed path logic if
still needed, add a regression test, and then remove the stale top-level
`~/.zshrc` after verifying other lines (Hermes) are covered by v3's local
configuration and path modules.

**Resolution (2026-12-19):** The normalized zsh/Bash/Fish PATH now includes
`${BUN_INSTALL:-$HOME/.bun}/bin`, and the shared path rebuild removes duplicate
and missing entries.

### H5 — Unmanaged configuration coverage

The companion inventory lists every currently unmanaged `.config` root and
the v2 modules that disappeared. Important gaps include:

- terminal/editor configs: Ghostty, Kitty, WezTerm, iTerm2, Neovim, VS Code,
  Cursor;
- CLI configs: `bat`, `btop`, `lazygit`, `yazi`, `bottom`, `fd`, `ripgrep`,
  `thefuck`, `k9s`, `lazydocker`, `gh-dash`, `cmux`;
- v2 modules `gh`, `mutt`, `lftp`, `presenterm`, `zellij`, `glow`, `htop`,
  `broot`, `delta`, `direnv`, `fastfetch` (some no longer exist on disk);
- `~/.config/nvim`, `~/.config/ghostty`, and `~/.config/wezterm` are nested Git
  repositories; copy/own them deliberately rather than nesting them in the
  chezmoi source by accident;
- `~/.config/nvim/.env` and `mcpservers.json` may contain credentials and must
  not be committed; `~/.config/gh/hosts.yml`, `~/.config/docker/config.json`,
  `~/.config/gcloud`, `.aws`, `.kube`, `.config/age/keys.txt`,
  `.config/secrets/ai-keys.sh`, and npm/opencode auth files are secrets.

The inventory marks what to migrate, what to back up outside Git, and what to
exclude.

### H6 — AI configuration and archive ownership

The shared AI files remain in `~/.dotfiles-v2-archive/config/ai` (36 KB), with
20 MB of generated skills. The live links in `~/.codex`, `~/.hermes`, and
`~/.claude.old` point there; active `~/.claude` and `~/.claude.json` are
unmanaged. Current AI app directories are large:

- `~/.codex` ~522 MB, `~/.hermes` ~11 GB, `~/.dsh` ~1.9 GB,
  `~/.lmstudio` ~4 GB, `~/.ollama` ~64 GB, `~/.gemini` ~29 MB,
  `~/.claude` ~6 MB.

Keeping memory/skills out of the public v3 repo is correct. Leaving them only
in a local v2 archive makes them a single point of failure and leaves the
active `.claude` config unowned. Recommendation: define a private/encrypted
backup or private repository for AI config and memory, exclude model/runtime
databases, decide which of `.codex`/`.hermes`/`.claude` are canonical, and
rotate any credentials stored in these directories.

### M1 — Profile drift and duplicate tool ownership

`definitions/profiles.toml` declares 234 distinct tool names while the global
mise lock contains 112. After the file's two alias mappings, 139 declared
names have no locked mise tool (for example `bash`, `zsh`, `fish`, `git`,
`curl`, `wget`, `openssh`, `gnupg`, `rustup`, `git-lfs`, `gitleaks`, and many
profile-only tools). The active profile was `full` at audit time, so the daily
machine worked, but switching profiles would not produce the documented tool set and the
profile file is not a reliable contract.

Actual Homebrew/mise overlap in the current data is small (four names:
`dive`, `gdu`, `python`, `ruby`) but it exists: Homebrew installs Python 3.11
and 3.14 while mise manages Python 3.15, and Ruby is present in both systems.
GPG Suite plus the Homebrew `gnupg` formula also gave two GPG stacks (resolved
by the 2026-12-20 GPG verification rebuild below).

Recommendation: make the profile lists reflect the real global mise toolchain,
or explicitly separate mise-managed tools from OS/Homebrew-owned tools; add a
generator check for profile drift; decide one owner for Python/Ruby/GPG; prune
or document the overlaps. The architecture's "no overlap" goal should match
the actual manifests.

### M2 — Shell startup performance

Measured with a non-TTY login/interactive zsh:

- minimal `zsh -fic exit`: ~6 ms median;
- v3 `zsh -lic exit`: ~1,260 ms median;
- `ruby -e 'print Gem.user_dir'` alone: ~31 ms per shell.

The zsh startup sources 66 tool modules and 13 function modules, 8 core
modules, 53 zinit declarations, Starship initialization, completion setup, and
per-shell permission/security work. Some cost is deliberate (owner check,
history setup), but most function definitions are not needed before first
prompt.

Recommendation: lazy-load tool wrappers, cache the Ruby user-gem directory,
avoid unnecessary per-shell chmod/find work, revisit the 53 zinit declarations
and plugin count, precompile stable shell files, and add a startup-time
regression check. Target a measured budget below ~300 ms and keep the current
`zinit wait`/turbo behavior.

### M3 — History volume and permission handling

`core/03-history.zsh` keeps up to 1,000,000 in-memory and on-disk entries.
The old `~/.zsh_history` (19 KB) and `~/.bash_history` (268 B) remain outside
the managed state. The custom `zshaddhistory` filter catches some patterns but
not every credential shape.

`hclean` writes `${HISTFILE}.tmp.$$` with the normal shell umask and replaces
the history file without setting its mode. Under the default 022 umask it can
leave a 0644 history file until a later security-module chmod; `hbackup` uses
plain `cp` too. The secure temporary-directory path is also made with
`mkdir -p` and a predictable `zsh-secure-${USER}-$$` name rather than
`mktemp -d`.

Recommendation: use a smaller explicit history budget (or document why 1M is
required), fix `hclean`/`hbackup` to create 0600 files and use `mktemp` for
temporary paths, review the redaction patterns, and decide whether Atuin's
local key/database should be in the encrypted backup.

### M4 — Shell security code edge cases

`core/06-security.zsh` contains useful controls (umask, SSH/GPG permissions,
bracketed paste, URL quoting, password redaction) but also some code that is
dead, misleading, or expensive:

- **Resolved 2026-12-19:** `disable -r hash` (ineffective), the unused
  `_mask_env_secrets`, and the unregistered `_check_command_source` helper
  were removed, with a Bats regression test.
- GPG `find -type f -exec chmod 600 {} \;` runs on every interactive shell;
  the current keyring has seven files, but this scales with keys.
- The root-only PATH check uses GNU `stat -c`, which is not portable on macOS
  (GNU coreutils may or may not be in front of BSD `stat`).
- The secure tmpdir uses `mkdir -p`, not an atomic private directory; clean it
  with a trap.

Recommendation: use `mktemp -d`, use a portable stat/`zstat` abstraction, and
move one-time permission normalization into bootstrap or make it conditional.
Keep the actual security controls and tests.

### M5 — Legacy backup and stale-state clutter

The old migration backups were deleted, but the home still contains:

- `~/.dotfiles.bak` 44 MB, `~/.dotfiles.old` 4 KB;
- `~/dotfiles.bak` 29 MB, `~/dotfiles.dev` 1.1 MB, `~/dotfiles.old` 16 MB;
- `.config/MBP` 90 MB, `.config/dev-nvim` 47 MB, `.config/nvim.bak` 7.6 MB,
  `.config/wezterm.bak` 2.2 MB, `.config/ghostty.bak` 216 KB,
  `.config/kitty.old` 112 KB, four `atuin.bak.*` directories;
- `~/.claude.bak` 3.3 MB (`~/.ssh.old` was removed separately on 2026-12-18);
- empty `~/.config/dev`, `~/.config/devbox`, `~/.config/topgrade.d.bak`;
- stale top-level `~/.zshrc`, `~/.profile`, `~/.allowed_signers`,
  `~/.zsh_history`, `~/.bash_history`.

These are unencrypted copies of old state and may contain credentials. They
are not in v3. Recommendation: verify anything still needed, move it to a
single encrypted archive if necessary, then remove; add a `.gitignore`-style
home hygiene list so new `.bak`/`.old` copies are visible. Do not add these
trees to the repository.

### M6 — Perl executable path and OTP build (resolved during audit)

The Fedora clean-room repeatedly failed while building Erlang. The visible
error was:

```
gmake[4]: *** No rule to make target '.../erl_compile_flags.h', needed by
'.../erl_bif_info.o'. Stop.
```

The actual build log showed the cause:

```
Can't locate File/Copy.pm in @INC ... at utils/make_compiler_flags line 24.
```

`mise where perl` returns the install root
(`.../installs/perl/5.44.0.1`), but the executable is under
`.../installs/perl/5.44.0.1/perl-<platform>/bin`. The bootstrap added
`$(mise where perl)/bin`, which does not exist, so OTP's configure selected the
distribution Perl. Debian and Arch ship `File::Copy` in their system Perl;
Fedora's minimal `perl-interpreter` dependency did not. This explained why only
Fedora failed.

The fix in `50187b2` uses `mise bin-paths perl` before the global toolchain
install. A local Fedora container then built Erlang 29.2 successfully. The
intermediate serialization commit `2e89974` (`install_env.MAKEFLAGS = "-j1"`)
was a misdiagnosis of the make error and has been reverted; no make workaround
remains.

Recommendation: keep the `mise bin-paths` step and validate it in the Linux
clean-room. If a downstream tool needs additional Perl modules, check
`perl -M<module>` explicitly instead of relying on whichever Perl is first on
PATH.

### L1 — Missing work include

The global mise lockfile has been upgraded to format version 5 with
`mise lock --global --upgrade`, which records the forge repository IDs.

`home/dot_gitconfig.tmpl` includes `~/.config/git/work.gitconfig` for
`~/Work/`, but that file does not exist. If there is a work tree, create it
privately (never in the public repo) or remove the includeIf when the work
identity is intentionally absent.

### L2 — Public-repository personal data

No secret values were found in tracked files by a pattern scan, and the latest
commit has a valid SSH signature. The public repo still exposes
`home/private_dot_ssh/private_allowed_signers` with a personal email/public
key, public host entries, and the installed-app inventory. This is not a
vulnerability, but it is intentional disclosure that should stay part of the
privacy decision (AI files were correctly kept out).

### L3 — Validation and CI gaps

- Local suite: 56 tests pass, plus `just doctor`.
- Clean-rooms exercise the full bootstrap on macOS and Debian/Fedora/Arch.
- There is no WSL clean-room, no Linux ARM64 clean-room, and no runtime startup
  or performance regression test.
- The regular macOS workflow can sit for 15 minutes and fail to acquire a
  hosted runner; that is capacity infrastructure, not a test failure. The
  clean-room macOS job is the stronger validation and should remain the
  authoritative path.
- `gitleaks` is listed in profiles but absent from the current global
  toolchain; the security task uses Syft/Trivy and the custom Git hooks.
  Consider adding a CI secret scan independent of local hooks.
- The clean-room runs are the best place to add a small assertion for
  Bun parity and for any new migrated config set.

### L4 — Bootstrap idempotence and speed

Bootstrap still runs package-manager setup on every invocation:

- `install-prerequisites.sh` installs prerequisites unconditionally;
- `scripts/install-system-packages.sh` installs the full package lists;
- Brew bundle always resolves the 88 formulae/54 casks;
- Homebrew/mise install is a 20–30 minute operation on a clean macOS runner.

This is acceptable for a fresh-machine contract, but a fast path for an
already-provisioned machine would make repeat runs cheaper. Recommendation:
detect completed prerequisites/packages where safe, keep a `--full` or
`DOTFILES_FORCE_PACKAGES=1` override for deliberate updates, and split
Homebrew into core/GUI or profile groups.

### L5 — Stale internal references

Two legacy path references point at files that do not exist in v3:

- `shells/shared/path.sh:69` adds
  `${DOTFILES_DIR:-$HOME/dev/src/github.com/ca971/dotfiles}/config/git/bin`, but v3 has no top-level
  `config/` tree;
- `tools/ghostty.zsh:7` refers to `shells/zsh/terminal/ghostty.zsh`, which is
  not present.

They are harmless today because `_add_path` checks for directory existence and
the Ghostty reference is only a comment, but they make the compatibility
surface harder to reason about. Update or remove them with the next shell
cleanup.

## What is already strong

- **Mise reproducibility:** locked toolchain, checksums, GitHub attestations,
  provenance settings, 24-hour release age, and explicit Aqua/Node verification.
- **Git hardening:** SSH commit/tag signing, `commit.gpgsign = true`,
  `allowedSignersFile`, `fsckObjects` on transfer/receive, signed commit
  verified, and active hooks at `~/.config/git/hooks`.
- **SSH defaults:** modern KEX/ciphers/MACs, `ForwardAgent no`,
  `PermitLocalCommand no`, `StrictHostKeyChecking ask`, 0600 config, and
  private local fragments.
- **Secret hygiene in the repo:** no login keys or AI memory in tracked files;
  private paths are kept in `local/` and `~/.ssh/local.d`.
- **Shell/dotfile coverage:** 167 managed targets, XDG layout, modern zsh core
  modules, theme selector, completion caching, and Git hooks.
- **Testing:** 56 local checks, Linux matrix clean-room, macOS clean-room,
  scheduled Linux run, and `doctor`.
- **Perl:** 5.44 is managed by mise, added to `required_tools` and the dev
  profile, installed before Erlang, and removed from OS package declarations.
  The bootstrap exposes the architecture-specific bin directory via
  `mise bin-paths perl` rather than assuming `$(mise where perl)/bin`.
- **Build reliability:** no distro Perl or make-serialization workaround is
  required for the Erlang build.
- **Migration cleanup:** the 25 GB pre-cutover backup and its smaller
  predecessor were deleted after validation; v1/v2 archives remain intact.

## Prioritized action plan

### P0 — Security and continuity

1. Review the remaining active RSA key and revoke/rotate it if unused;
   `~/.ssh.old` has already been removed.
2. `chmod 600` on `local.env`, `secrets.zsh`, both `gitconfig.local` files,
   and `chmod 600` on `local.zsh`; enforce in bootstrap.
3. Fix Bun parity in zsh and remove the stale top-level `~/.zshrc` only
   after the migration.
4. Define an encrypted/private backup strategy for SSH, GPG, cloud, AI, and
   local secrets. Do not add secrets to Git.

### P1 — Supply chain and configuration coverage

5. Pin GitHub Actions, container images, zinit/plugins, and a bootstrap
   release/checksum. Add a reviewed update workflow.
6. Migrate portable terminal/editor/CLI configs from the inventory in small
   batches; keep secrets and runtime state separate.
7. Decide the AI archive/active-config ownership and back it up privately.
8. Add the missing v2 modules that are still wanted; retire the rest.

### P2 — Architecture, performance, hygiene

9. Align `definitions/profiles.toml` with the real global toolchain and resolve
   Python/Ruby/GPG ownership. Add a profile-drift test.
10. Reduce zsh startup, cache Ruby, lazy-load tool functions, and add a
    startup-time test.
11. Fix history sizes/permissions, remove dead security helpers, and use
    `mktemp` for secure temp dirs.
12. Clean up old dotfiles/config clones and verify the remaining `.bak`/`.old`
    trees are not the only copy of anything needed.

### P3 — Documentation and validation

13. Add CI secret scanning, WSL/ARM64 coverage if those targets matter, and
    Bun/config-presence tests.
14. Add a bootstrap fast path for already-provisioned hosts.

## Post-audit validation

Validation of code baseline `50187b2`:

- local `just check`: 56/56, plus `just doctor`;
- Linux clean-room full, run `50338861015`: Fedora 8m29, Debian 5m37, Arch
  8m24 — all successful;
- standard CI, run `50338860377`: Ubuntu job successful;
- standard macOS check, run `50338860372`: successful.

The macOS full clean-room, run `50332557531`, passed in 27m17 on the preceding
Perl-integration commit `7e9fb72` (before the corrected Perl bin-path and the
removal of the unused make serialization). The final commit's macOS standard
check passes; a full macOS clean-room was not rerun for the two-line Linux
bootstrap/path correction.

Earlier Linux clean-room runs on `7e9fb72` and `2e89974` passed Debian and Arch
but failed Fedora because the bootstrap selected the distro Perl, which lacked
`File::Copy`. That failure is resolved in `50187b2` and was reproduced locally
in a Fedora container before the clean-room rerun.

### Post-remediation clean-room validation (2026-12-19)

- Linux clean-room, run `50468350309`: Debian 6m38s, Arch 8m51s, Fedora
  9m41s — all successful.
- macOS clean-room full, run `50468347818`: successful in 34m50s.
- Standard CI and macOS checks for `f4768d2`: both successful.

### Machine-profile refactor validation (2026-12-19)

- Local `just check`: 77/77; `just doctor` and `just security` pass.
- Linux clean-room, run `50476403844`: Fedora 7m02s, Arch 8m41s, Debian
  9m13s — all successful.
- macOS clean-room full, run `50476401503`: successful in 51m01s.
- Standard CI and macOS checks for `4665315`: both successful.

### Flatpak application-layer validation (2026-12-19)

- Local `just check`: 80/80; `just doctor` and `just security` pass.
- Linux clean-room, run `50488297662`: Fedora 10m10s, Arch 8m05s, Debian
  10m05s — all successful with `DOTFILES_SKIP_FLATPAK=1`.
- macOS clean-room full, run `50495024585`: successful in 33m38s after
  an initial hosted-runner communication loss (`50488295041`).
- Standard CI and macOS checks for `1955214`: both successful.

### Shell PATH normalization validation (2026-12-19)

- Local `just check`: 84/84; `just doctor` and `just security` pass.
- Linux clean-room, run `50502231222`: Debian 10m03s, Fedora 7m07s, Arch
  9m13s — all successful with `DOTFILES_SKIP_FLATPAK=1`.
- macOS clean-room full, run `50502234312`: successful in 31m18s.
- Standard CI and macOS checks for `aff1e86`: both successful.

### Security and shell hardening validation (2026-12-19)

- Local `just check`: 127/127; `just doctor` (including lock-check) and
  `just security` pass.
- `just security` now also runs gitleaks over the full Git history; the
  working-tree Trivy scan remains.
- `just startup` with `LS_COLORS` removed: local median 268.1 ms against the
  300 ms budget; the macOS clean-room runner additionally passed with its
  shared-runner cap of `STARTUP_BUDGET_MS=800`.
- CI and macOS succeeded on `08bac71` (runs 50533450459 and 50533450370).
  Linux clean-room run 50530189866 passed Arch, Debian and Fedora on
  `47f6478` (the subsequent diff only changes README and the macOS workflow);
  macOS clean-room full run 50533455436 passed on `08bac71`.
- CI exposed three platform-only test issues, now fixed: the PATH login test
  started an `ssh-agent` that kept Bats' stdout open on Linux (it now supplies
  a dummy `SSH_AUTH_SOCK`); UX helper tests sourced `.zshenv` and picked up
  real `docker-compose`/`kubectl` instead of their stubs (they now run with
  `zsh -f`); the startup benchmark now ignores asynchronous cache writes during
  temp-directory cleanup.
- Follow-up: the post-merge hook no longer uses Bash 4 associative arrays. A
  real merge regression exercises its directory, lockfile, workflow and
  action-deduplication summaries; local `just check` is 128/128 and
  `just doctor` passes.

### Git hooks source-of-truth cleanup (2026-12-19)

- The dotfiles source `home/dot_config/git/hooks/` is deployed by chezmoi to
  `~/.config/git/hooks/` and selected globally through `core.hooksPath`; the
  global `init.templateDir` is unset and no active hook relies on
  per-repository copies.
- Inactive copies (30 files from six local repositories) were archived in
  `~/.local/state/dotfiles/legacy-git-hooks-20261219.tar.gz` and removed after
  verifying that no repository had a local `core.hooksPath` override.
- `git hooks` reports the effective directory, source and overrides;
  `git hooks --check` is part of `just doctor`. New-repository, override and
  stale-copy regressions were added to `tests/git.bats`.
- `pre-commit` now reports skipped missing tools and supports an opt-in strict
  mode; the summary counts OK/warnings/skipped. Config parsing no longer goes
  through `xargs`, and commit-msg/config/strict regressions were added.
- `pre-push` now re-runs the full `pre-commit` checker set on every pushed
  snapshot via a temporary worktree, honours skip configuration, and no longer
  assumes Neovim release files; tag paths and protected branches are
  configurable. ShellCheck/Ruff revalidation and skip regressions were added.
- `git hooks --all` provides an all-files pass over the HEAD snapshot via a
  temporary worktree; the worktree is removed on exit. Regression tests cover
  the valid/invalid JSON paths and cleanup. The smoke run exposed and fixed a
  false positive on GitHub Actions `${{ secrets.* }}` references.
- Local `just check`: 139/139; `just doctor` passes.

### Git hooks optimization pass (2026-12-20)

- `gitleaks` joined the global DevSecOps mise toolchain and `pre-commit` now
  runs `gitleaks git "$REPO_ROOT" --staged --no-banner --redact` when the
  checker is enabled, while the dependency-free regex scanner remains.
- Every external checker invocation has a configurable wall-clock timeout
  (`[pre-commit] timeout_seconds`, default 300 s) using GNU timeout,
  `gtimeout` or a Perl alarm fallback.
- `pre-push` can enforce signatures for pushed commits with
  `[pre-push] verify_signatures = true`; it is opt-in because GitHub-created
  merge commits are commonly unsigned.
- Hidden timeout notices on stderr are preserved via a dedicated fd so the
  user sees the reason even when checker chatter is suppressed.
- Local `just check`: 142/142; `just doctor` passes.
- Parallelism and a lefthook/pre-commit migration were evaluated and deferred:
  the custom hook semantics are still tested Bash behavior; the remaining
  work is an orchestration rewrite, not a hook fix.

### Git config modularization and safety pass (2026-12-20)

- `~/.gitconfig` is now a thin include root. Signing, core/network, UI,
  services, maintenance and aliases live in numbered modules under
  `~/.config/git/config.d/`; only the private identity is included once.
  Dead `~/Work` and duplicate `~/dev`/`~/OSS` includeIf entries were
  removed. `user.useConfigOnly = true` prevents guessed identities.
- The contradictory `pull.rebase = true` + `pull.ff = only` combination was
  fixed by removing `pull.ff`; diverged pulls rebase instead of aborting.
  `push.default = simple` replaces `current`.
- Destructive aliases (`hard`, `nuke`, `nevermind`, `clean-all`) now go
  through the `git-confirm` helper and require an explicit yes. `wip` requires
  paths instead of `git add -A`; `deploy`, `prm` and `gone` were made less
  aggressive; the delta file link uses `file://` rather than `vscode://`.
- Tests cover the include graph (including a `~/dev` repo), policy
  values, `git-confirm` cancel/confirm paths, alias hardening and the
  template-rendered credential helper. Local `just check`: 145/145;
  `just doctor` passes.

### Git signing hardening (2026-12-20)

- `allowed_signers` entries now carry `namespaces="git"`, restricting the
  trusted key to Git signatures; the duplicate trailing email comment was
  removed. Verification of a signed commit still passes with the restriction.
- New `git signing-doctor` checks the SSH format, commit/tag signing, identity,
  signing key fingerprint, private-key permissions and passphrase, and the
  matching allowed-signers principal/key/namespace. `--github` also compares
  the fingerprint with registered GitHub signing keys and warns when the same
  key is also registered for authentication.
- The local check is part of `just doctor`; the GitHub check is explicit.
  Tests cover a coherent fixture, the missing-namespace failure, missing
  identity and the deployed namespaced entry. Local `just check`: 147/147;
  `just doctor` passes.

### Git signing key rotation (2026-12-20)

- Created `~/.ssh/id_signing_ed25519` (Ed25519, passphrase-protected) for
  commit/tag signing only; the passphrase is stored in the login Keychain as
  `dotfiles.git-signing`. The GitHub authentication key remains
  `~/.ssh/id_github_ed25519` and is no longer used for signing.
- Registered `ca971 Signing Key (dedicated)` with GitHub, then removed the old
  shared key from GitHub Signing Keys while keeping it as an authentication
  key. `git signing-doctor --github`: 10 checks OK, 0 warning, 0 failure.
- `allowed_signers` trusts the new key in the Git namespace. The previous key
  remains as a historical entry bounded by
  `valid-before="20261220130000Z"`; old commits verify locally and GitHub
  persistent verification still reports the old commit valid.
- A commit signed with the dedicated key verifies both locally (`%G?=G`) and
  through the GitHub API. `just check`: 147/147; `just doctor` passes.

### SSH agent model refactor (2026-12-20)

- macOS now uses only the launchd `com.openssh.ssh-agent`. `zprofile` recovers
  its socket with `launchctl getenv SSH_AUTH_SOCK` when the variable is lost
  and never starts a shell-owned `ssh-agent -s` on Darwin. The concurrent
  oh-my-zsh ssh-agent plugin was removed.
- Three stale `ssh-agent -s` processes (2447, 2448 and 57351), their sockets
  under `~/.ssh/agent/` and the caches `~/.ssh/environment-*` and
  `~/.local/state/ssh/agent-env` were cleaned up. The launchd agent remained
  the single canonical agent. On Linux the state-file fallback validates the
  socket, uses `ssh-agent -s -t 8h` and writes the state file with mode 0600
  only when the agent actually responds.
- New `git signing-load` loads the dedicated signing key with a configurable
  TTL (8h default, `--reload` reapplies it), reading the passphrase from the
  Keychain via a temporary `SSH_ASKPASS` helper. `git signing-doctor --agent`
  checks the live socket, process/identity counts and that the signing key is
  loaded and usable; `just doctor` invokes it with `--if-configured --agent`.
- Tests start disposable agents with short `/tmp` sockets and always kill them
  in teardown. Coverage includes the macOS launchd-only policy, TTL load,
  reload/expiry and the doctor agent check. Local `just check`: 149/149.

### Dotfiles cheat sheet (2026-12-20)

- Added `docs/CHEATSHEET.md`: daily loop, change-location map, bootstrap and
  profiles, shell helpers, Git hooks/signing/agent, tmux, AI/maintenance and a
  troubleshooting table.
- Added `dotfiles-cheatsheet` (pager, `--plain`, case-insensitive search) and
  `just cheatsheet`; README and the documentation map link to the reference.
- Two Bats tests cover deployment, headings, help, plain output and search
  misses. Local `just check`: 151/151.

### AI handoff memory and DSH backup (2026-12-20)

- Added `docs/AI-MEMORY.md`, the curated cross-AI handoff: user working
  agreement, architecture invariants, PR chronology (with test counts), key
  decisions, deferred work, practical state and raw-transcript pointers.
- `AGENTS.md` now points every future collaborator to the memory file and
  requires updating its snapshot/chronology after substantial changes.
- `just backup-ai` now includes `~/.dsh` (all session transcripts, storages,
  attachments, presets and profile configs) and excludes pnpm store, caches,
  logs, tools, `node_modules` and plugin-manager logs.
- `docs/AI-BACKUP.md` documents the zstd JSONL transcript format and a
  message-extraction command. A Bats test exercises the backup with a fake
  `age`, checking DSH inclusion and cache exclusions. Local `just check`:
  153/153.

### GPG verification rebuild (2026-12-20)

- `git log --show-signature` failed only on GitHub merge commits with
  `Can't check signature: No public key`; local commits were verified in SSH.
  The active keyring lacked GitHub's web-flow public key
  `B5690EEEBB952194` (`968479A1AFF927E37D1A566BB5690EEEBB952194`).
- Imported the official `https://github.com/web-flow.gpg` bundle (current key
  plus expired historical key) and set ownertrust. All 14 merge commits then
  verified as `G`; no change to `gpg.format=ssh`, the dedicated SSH signing
  key or allowed-signers.
- Consolidated one GPG home: kept the XDG home, migrated four legacy public
  keys, archived both homes in
  `~/.local/state/dotfiles/gnupg-pre-consolidation-20261220.tar.gz`, moved the
  old home to `legacy-gnupg-20261220` and made `~/.gnupg` a symlink to
  `~/.local/share/gnupg`. Both paths now show the same 36 public keys and no
  secret keys. The old agent was stopped.
- Removed GPG Suite from `manifests/sources/Brewfile` and
  `/usr/local/MacGPG2/bin` from the PATH definition. The local cask uninstall
  requires an administrator password; the sourced manifest and the managed
  PATH no longer provision or prefer MacGPG2.
- Restored the v2 GPG hardening in `gpg.conf` (display, algorithm preferences,
  HKPS keyserver, no-honor-keyserver-url, TOFU+PGP), set agent TTL/external
  cache policy, added `dirmngr.conf`, and kept `enable-ssh-support` unset.
  `use-keyboxd` was tried and reverted: it opened an empty alternate database;
  the classic `pubring.kbx` remains authoritative.
- Fixed `gpg-info` to report managed files (not only symlinks) and correct
  secret-key counts. Tests also isolate `GNUPGHOME` to the disposable home.
  Local `just check`: 155/155.

### Age-encrypted dotfiles (2026-12-20)

- Added a dedicated post-quantum age identity at
  `~/.config/age/dotfiles-pq.txt` (mode `600`, directory `700`) and its public
  recipient to the managed `chezmoi.toml`. The identity remains outside Git and
  must be copied manually to Proton Pass for new-machine recovery. The older
  age identity remains only for the AI memory backup.
- `~/.config/chezmoi/chezmoi.toml` is now managed (mode `600`), with top-level
  `encryption = "age"`, the identity/recipient block and
  `sourceDir = "~/dev/src/github.com/ca971/dotfiles"`. `bootstrap.sh` seeds it when missing so the first
  apply can decrypt.
- `git/local.gitconfig` and `secrets/ai-keys.sh` now deploy from
  `encrypted_private_*.age` sources. Their live modes remain `600`.
- Migrated the public portable configs `bat`, `bottom`, `btop`, `cmux`, `fd`,
  `gh/config.yml`, `gh-dash`, `k9s`, `ripgrep` and `thefuck/settings.py`, plus
  the four private `~/.ssh/local.d` fragments. Two commented `kiro` template
  references in cmux were removed to preserve the vendor-clean test; its JSONC
  source is a literal `.json.tmpl` so the strict JSON hook skips it.
- `bootstrap.sh`, `just plan`, `just doctor`, the Bats helper and tests
  exclude encrypted targets when no age identity exists; clean-room `status`
  does the same. Chezmoi's builtin age can decrypt the PQ identity even before
  an `age` binary is installed. Three Bats tests cover config/modes, ciphertext
  and the migrated public files. Local `just check`: 158/158.
- Not migrated by design: SSH private keys, `gh/hosts.yml`, cloud/Docker
  sessions, Keychain entries, AI state and `local/` (to be rehomed separately).
  See [SECRETS.md](SECRETS.md).

### Secondary shells — Lot 1 foundation (2026-12-20)

- Added [SHELLS.md](SHELLS.md): the measurable 8/10 contract, canonical sources
  and baseline scores (Bash 5.5, Fish 6.5, Nushell 4.5, PowerShell 0/10).
- Removed the extra `shells/nushell` copy; `home/dot_config/nushell/` is now
  the only Nushell source. Updated the cutover test and the SSOT/README text
  that still described the deleted tree.
- Restored the missing tool hooks: Bash now initializes `fzf --bash` and
  Atuin, and Nushell sources its generated Atuin file. Smoke-tested live
  Fish, Nushell and Bash loads.
- Pinned Fish 4.9.3 and Nushell 0.117.0 in `.mise.toml` and regenerated
  `mise.lock`, so the test suite runs with the same versions on the Linux and
  macOS CI jobs.
- Added `tests/shells.bats` (six tests): contract/documentation guard, Fish
  syntax, Nushell parse-check, isolated fish and nu smoke tests, and
  fzf/Atuin hook coverage. Smoke tests use an absolute interpreter and strip
  the real HOME's mise shims from PATH so they cannot touch the live
  environment. `just check`: 164/164.

### Secondary shells — Lot 2 native environment, aliases and budgets (2026-12-20)

- Generated native environments from `definitions/env.toml`:
  `shells/fish/generated/env.fish` and
  `home/dot_config/nushell/generated/env.nu`. Fish no longer imports the
  generated POSIX fragment into Bash and Nushell no longer sources it via
  Bash+Python. Defaults, conditions, platform gates and the 80 variables are
  covered by generator tests.
- The only remaining environment bridge is the machine-local
  `local/local.env`: it can contain arbitrary POSIX code, is still sourced by
  Bash for Fish/Nushell, and only its exported names are imported after the
  native environment. The canonical environment never round-trips through
  another shell.
- Generated portable aliases from `definitions/aliases.toml`:
  `shells/bash/generated/aliases.bash` and
  `shells/fish/generated/aliases.fish`. The conservative filter emits 275 of
  297 aliases (those without `$`, command substitution, pipelines, lists,
  redirections or semicolons) and keeps the group tool/platform guards. 22
  complex aliases remain zsh-only. The frozen `compat/aliases.*` snapshots
  were removed; `compat/` now holds only the zsh theme assets.
- Nushell caches zoxide/Atuin/carapace init in
  `$nu.cache-dir/dotfiles/tool-inits.nu`; Fish caches starship/zoxide/Atuin/
  direnv/fzf/carapace/navi init in
  `$XDG_CACHE_HOME/dotfiles/fish/tool-inits.fish`. Cache stamps use resolved
  tool paths, so a versioned mise upgrade rebuilds the cache; in-place
  Homebrew upgrades that keep the same path require deleting the cache
  directory (documented in `SHELLS.md`).
- `just startup` now measures zsh, Bash, Fish and Nushell with one warm-up and
  the median of five runs. Default median budgets: 300/600/400/250 ms. The
  clean-room `STARTUP_BUDGET_MS` override applies to all four. Secondary
  shells use a small base PATH to avoid measuring the expanded `mise exec`
  PATH; zsh keeps its previous protocol. Local medians at this checkpoint:
  zsh 278 ms, Bash 487 ms, Fish 216 ms, Nushell 129 ms.
- New Bats tests cover native environment variable coverage, portable alias
  generation, the native-env wiring and cache artifacts. `just check`:
  167/167. The remaining items for Lots 3–4 are PowerShell, command/keybinding
  parity and the final scorecard.

### Secondary shells — Lot 3 PowerShell 7 (2026-12-20)

- Added PowerShell 7.7.1 to the repository toolchain, `powershell = "latest"`
  to the global mise toolchain and `powershell` to the `dev` feature (so the
  workstation profile selects it). Repository and global lockfiles were
  regenerated.
- Added `home/dot_config/powershell/Microsoft.PowerShell_profile.ps1`. It
  sets `DOTFILES_DIR` when needed, loads the generated native environment,
  imports only exported names from `local.env` (Bash+Python fallback),
  rebuilds PATH from the generated PowerShell path candidates, configures
  PSReadLine history/prediction, selects the Starship theme, and loads local
  PowerShell overrides from `local/local.ps1`.
- Generated `home/dot_config/powershell/generated/env.ps1` from all 80 env
  definitions, including platform gates, the Starship theme condition, and a
  safe `tty` probe that does not abort when no TTY is present. Generated
  `path-candidates.ps1` with the same candidate order and PATH cleanup as
  the other shells.
- Starship/zoxide/direnv/Atuin init output is no longer spawned on every
  startup: the PowerShell init cache in `$XDG_CACHE_HOME/dotfiles/powershell/tool-inits.ps1`
  is keyed by resolved tool paths. direnv is emitted first because its hook
  contains `using namespace` statements that must precede other statements.
- The 263 portable PowerShell alias functions live in the generated
  `DotfilesAliases` PowerShell module (`.psm1` + `.psd1` manifest) under
  `home/dot_local/share/powershell/Modules`. The profile replaces conflicting
  native aliases with `Set-Alias` entries pointing to
  `DotfilesAliases\<name>`; the module is auto-loaded on the first alias
  invocation. The AllScope `md` alias is left native. Self-referential
  commands (`cp`, `mv`, `rm`, `ping`) and keyword-led commands (`q`/`exit`)
  remain uncovered.
- `just startup` now measures PowerShell too (default 1,000 ms budget).
  `STARTUP_BUDGET_MS` keeps its historical zsh meaning and scales every
  per-shell budget by the same ratio, so clean-room `600`/`800` no longer
  applies an artificial 600 ms cap to PowerShell. Local medians at this
  checkpoint: zsh 279, Bash 477, Fish 205, Nushell 127, PowerShell 852 ms.
- The Fedora clean-room showed that PowerShell/.NET aborts without ICU.
  Added `libicu` to the Fedora package source for all profiles and regenerated
  `manifests/fedora-packages.txt`.
- Added `tests/powershell.bats` (parse, manifest, isolated smoke and lazy
  module checks) and extended generator coverage for all env variables,
  PATH candidates and the alias module. `just check`: 170/170.

### Secondary shells — Lot 4 finish and scorecard (2026-12-20)

- Generated 199 Nushell aliases from `definitions/aliases.toml`, excluding
  Nushell builtin names/commands, self-references and platform-specific
  entries. They are sourced before `config.nu`'s custom commands so those
  native commands retain precedence. The file adds a little under 6 ms to the
  measured startup (Nu remained at about 133 ms).
- Added `home/dot_config/readline/inputrc` for Bash completion case folding,
  completion menu behavior and Ctrl-P/Ctrl-N/arrow history search.
  `INPUTRC` already pointed there; the file is now deployed by chezmoi.
- Final local startup medians: zsh 278, Bash 478, Fish 205, Nushell 133,
  PowerShell 850 ms. All per-shell budgets pass. Final `just check`: 171/171;
  `just doctor` passes. The final scorecard in `docs/SHELLS.md` records
  Bash 8.0, Fish 8.5, Nushell 8.0 and PowerShell 8.0 with their remaining
  limits (complex/zsh-only aliases, Nushell un-gated alias dependencies and
  absent fzf/direnv hooks, PowerShell fzf/Windows host limits, and the
  `local.env` compatibility bridge).

### Starship prompt and theme resolver refactor (2026-12-21)

- Replaced shell-specific theme detection and the duplicated deployed
  selectors with one `themes/starship-selector.sh`. Bash/zsh source it and
  re-resolve after local overrides; Fish, Nushell and PowerShell call
  `--print-theme`. The resolver has an allowlisted `DOTFILES_STARSHIP_THEME`
  input, an optional deterministic `DOTFILES_STARSHIP_CONTEXT`, and defaults
  to powerline. `STARSHIP_THEME` is now derived; invalid overrides warn and
  cannot escape the theme list. `STARSHIP_CONFIG` was removed from
  `definitions/env.toml`, so the resolver is the only owner.
- Made the shell indicator textual in all themes (`zsh`, `bash`, `fish`,
  `nu`, `pwsh`), added right prompts and failure status, raised the timeout
  robustness to `command_timeout = 800` and `scan_timeout = 30`, disabled Git
  submodule scanning, hid username/hostname locally and removed duplicate
  prompt tokens. Fixed nerd's missing `$os`, powerline's missing `$git_state`
  and `$virtualenv`, and nerd's missing Lua/Ruby modules; removed the dead
  `git_metrics` configuration.
- Added `docs/STARSHIP.md`, `scripts/validate-starship.py` and
  `tests/starship.bats` (5 tests: invariants, resolver precedence/validation,
  single source, rendered labels/status, all-shell env consistency).
  `just check`: 176/176. Local startup medians after the refactor: zsh 278,
  Bash 487, Fish 219, Nushell 135, PowerShell 886 ms; every budget passes.
- The three theme TOML files remain separate, edit-friendly files (Starship
  has no include) guarded by the validator and render tests; the palette is
  still duplicated across them.

### PowerShell alias case-collision hotfix (2026-12-21)

- PowerShell resolves function names case-insensitively, but the generated
  `DotfilesAliases` module exported both `ls` and `lS`, plus `lx` and `lX`.
  The later `lS` definition overwrote `ls`; its eza command uses
  `--total-size`, so `ls` recursively computed directory sizes and hung
  (cancelled after 23 s in the reported session). `POWERSHELL_ALIAS_CASE_COLLISION_SKIP`
  now drops the uppercase-only variants, keeping `ls` and `lx`; the manifest
  now exports 263 functions. The generator raises if another case-insensitive
  collision appears.
- Updated the eza alias source to `--icons=auto`; eza 0.23.5 accepts an
  optional value after `--icons`, and the bare flag swallowed a following
  path argument in `ls <path>`.
- Extended the generator test to reject case-insensitive manifest collisions
  and bare `--icons`; the PowerShell smoke test now verifies that loaded `ls`
  is a function and not the `--total-size` definition.

### StyLua pre-commit recovery hint (2026-12-21)

- A reported failed commit on a Lua test file was correct: the staged index
  snapshot still contained an unformatted one-line conditional while the
  worktree had been formatted (`AM` status), so the hook was checking the old
  snapshot. The hook message did not mention the mandatory re-stage step.
- The StyLua failure now shows NUL-safe `git diff --cached --name-only -z
  '*.lua' | xargs -0 stylua` and matching `git add --` commands, plus a note
  that pre-commit checks the staged snapshot. Added the corresponding
  procedure to `docs/GIT-HOOKS.md` and a Bats test: `just check` 177/177.

### `git hooks --formatters` command reference (2026-12-21)

- Added a `--formatters` mode to `git-hooks` that prints the extension-specific
  formatter command list from any Git work tree, separated from lint/syntax-only
  checks, and reminds to re-stage after a formatter rewrites the worktree.
  It covers Ruff/Black, StyLua, Taplo, Prettier/Biome, gofmt, rustfmt and
  `terraform fmt`, plus ShellCheck, yamllint, JSON syntax, markdownlint,
  stylelint and hadolint. `docs/GIT-HOOKS.md` and the cheat sheet reference the
  command; `tests/git.bats` covers its output and help. `just check`: 178/178
  and `just doctor` passes.

### Neovim-guided formatter coverage (2026-12-21)

- Aligned a pragmatic subset of the Neovim `formatters_by_ft` configuration
  with the global pre-commit hook: Prettier now also covers CSS/SCSS/LESS,
  HTML, JSON/JSONC, Vue and Handlebars; clang-format covers C/C++ headers and
  sources; shfmt covers `.sh`/`.bash` via the repository `.editorconfig`; and
  fish_indent covers `.fish`. Prettier, clang-format and shfmt were added to
  the global mise toolchain and profiles, with the global lock refreshed.
- Markdown/YAML were deliberately not routed through Prettier in this pass:
  21 existing documentation/config files would require a large reformat.
  `.zsh` stays ShellCheck-only (the Neovim sh language pack uses shfmt only for
  sh/bash), and Svelte/Astro need additional Prettier plugins.
- The Fish generator now normalizes generated env/alias/path output through
  the Fish builtin (`fish -c fish_indent`; the Linux tarball has no separate
  binary); the handwritten Fish config was normalized too, and the related
  generator assertions were updated for its minimal quoting.
  `git hooks --formatters` and GIT-HOOKS docs list the new commands.
  Added a hook coverage test: `just check` 179/179; doctor passes.

### Starship tmux indicator and zoom magnifier (2026-12-21)

- Added `scripts/starship-tmux.sh`, invoked from a `[custom.tmux]` module in
  all three themes. It is gated by `$TMUX`, reads
  `#{window_zoomed_flag}` for the current `TMUX_PANE`, and prints
  ` tmux` normally or `󰍉 tmux` when the pane is zoomed. The custom module is
  referenced as `$custom` in the format (not `$tmux`).
- Replaced the tmux window-list zoom badge `⤢` with the Nerd Font magnifier
  `󰍉` in both inactive and active window formats; README/STARSHIP docs
  describe the prompt and window-list behavior.
- Added a Starship test for normal/zoomed/absent tmux and rendered all three
  themes with a stubbed tmux binary; added a tmux test for the conditional
  `window_zoomed_flag` formats. `just check`: 181/181, doctor and
  `validate-starship.py` pass.

### Starship tmux custom-module token fix (2026-12-21)

- `$custom.tmux` is not a Starship custom-module token: the format parser
  expanded it as `$custom` followed by the literal `.tmux`. That rendered
  ` tmux .tmux`, repeated tmux text, and left an unstyled literal breaking
  the Powerline separators. All three themes now use `$custom` (the only
  custom module is `tmux`), and the render test asserts no `.tmux` suffix.
  `just check`: 181/181, `validate-starship.py` and doctor pass.

### Powerline spacing polish (2026-12-21)

- Removed the trailing space from Powerline's `custom.tmux` format so the
  teal segment ends on the `x` of `tmux` and the separator follows directly.
- Added a conditional leading space inside `git_status` (appears only when a
  status symbol is present) and a conditional leading space to the Lua format.
- Added a Starship render test for a temp repo with `main`, an indexed file
  (`main 󰐖`) and `init.lua` (`v…  v…`); the tmux test also asserts no trailing
  `tmux ` in Powerline. `just check`: 182/182; doctor passes.

### Legacy dot CLI audit and cheat sheet (2026-12-21)

- Audited the untracked local snapshot in `~/bin/dot` and `~/bin/dot.d`
  (32 top-level commands, 18 modules, 1,098 lines): **3/10**, recommend
  retiring it and replacing it with a small source-controlled v3 front end.
  Only shell-wrapper `dot theme <name>`, interactive zsh `dot theme` and
  `dot cd` still work; the rest exits 126 at the non-executable entry point.
- Blocking findings: source not tracked/tested; module root
  `$DOTFILES_DIR/bin/dot.d` missing; stale paths (`ssot/`, `generated/`,
  `scripts/doctor.sh`); missing `secret` module; user arguments interpolated
  into `zsh -ic` (command injection); unencrypted backup includes
  `local/local.env`, `local/local.zsh` and SSH fragments; restore trusts
  archive contents. See [DOT.md](DOT.md) for the scorecard, keep/remove table
  and complete command reference.
- Added `dotfiles-cheatsheet --dot` (pager/`--plain`/search) and linked
  `docs/DOT.md` from README/CHEATSHEET; added Bats tests for the helper and
  for coverage of all 32 top-level dispatcher commands. `just check`:
  183/183; doctor passes. No legacy mutating command was executed.

### Zsh completion for the legacy dot CLI (2026-12-21)

- Added `home/dot_config/zsh/completions/_dot` covering the audited legacy
  surface: all 32 top-level commands and their aliases, nested actions for
  theme/generate/ssh/git-sign/nix/terminal/editor, plus dynamic completion for
  SSH hosts, SSH/backup archives, Git refs and repository paths.
- `04-completion.zsh` registers `_dot` explicitly after compinit, so the new
  file works after `just apply` even while the 24-hour compdump is fresh.
- Documented in `docs/DOT.md`/`docs/CHEATSHEET.md`; added
  `tests/completion.bats` for candidates, dynamic arguments and deployment.
  This first implementation is zsh-only; the legacy CLI remains unaudited
  outside Git and mostly non-functional. `just check`: 184/184; doctor passes.

### v3 dot CLI and current-surface completion (2026-12-21)

- Replaced the broken legacy entry point with the source-controlled
  `home/dot_local/bin/executable_dot` (deployed at `~/.local/bin/dot`, version
  3.1.0). It supports `status/info`, `doctor`, `check`, `plan`, `apply`,
  `generate`, `theme list|preview`, `edit`, `path`, `cheatsheet`, `cd`, `help`
  and `version`; repository mutations delegate to `just`. The old `~/bin/dot`
  snapshot is shadowed by PATH order and is no longer invoked.
- Rewrote the zsh completion to the new surface (theme, pathshow options,
  repository edit paths) and added `tests/dot.bats` plus updated completion
  tests. `just check`: 186/186.
- Environment note: a running `topgrade --yes` was blocked for ~40 minutes on
  its `just generate && just apply` post-hook because
  `~/.config/mise/mise.lock` had newer versions (18.29) than the tracked
  source (18.28); `chezmoi apply` waited on the interactive conflict prompt.
  The stuck `chezmoi` was interrupted, and the new dot files were deployed
  with a scoped `chezmoi apply` so the lock conflict was not overwritten.
  That conflict (and the topgrade non-interactive hang) remains unresolved:
  accept the destination with `chezmoi add ~/.config/mise/mise.lock` and
  commit after review, or restore the source with a scoped `chezmoi apply
  --force`. Do not force the whole tree blindly.

### Topgrade mise.lock conflict resolved (2026-12-21)

- Accepted the destination lock produced by topgrade: imported the newer
  `home/dot_config/mise/mise.lock` (16 tools updated: atuin 18.29,
  awscli 2.44.5, bun 1.5.0, just 1.60, starship 1.28.1, mycli 2.33.3, etc.),
  added the mycli 2.33.3 sidecar and removed the superseded mycli 2.33.2
  sidecar from source.
- Re-applied with `just apply`: `just lock-check` passes and `just doctor`
  returns 13/13. The old destination sidecar 2.33.2 may remain unused outside
  the repository; the source only references 2.33.3.

### Stable signing-load TTL test (2026-12-21)

- The macOS test used `--reload --ttl 1` and checked presence after
  `ssh-add`; on a slow runner the one-second lifetime expired before the
  verification and produced a false failure. The test now loads with a
  5-second TTL and sleeps 6 seconds before asserting expiry. The production
  TTL/agent logic is unchanged.
