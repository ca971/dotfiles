# Contributing

1. Branch from `main` (`feat/...`, `fix/...`, `docs/...`), one topic per PR.
2. Make the change and run the checks: `just check`, `just doctor`,
   `just lock-check`.
3. Regenerate generated files with `just generate` — never edit them by hand.
4. Keep docs in sync (`README.md`, `MEMORY.md`, `docs/`), and update the test
   count when adding Bats tests.
5. Commit messages follow Conventional Commits; commits are signed.
6. CI runs Ubuntu (x64 + arm64), macOS, three Linux clean-rooms, three BSD
   VMs and Windows. macOS runner-capacity failures (`job was not acquired by
   Runner`) are retried automatically by `macos-capacity-retry.yml`, not code
   failures.

See `AGENTS.md` for the full operating rules and `docs/SCORECARD.md` for the
quality rubric.
