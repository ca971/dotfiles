# Repository hardening (after `gh repo create`)

Run from the repository directory; `gh` resolves `<owner>/<name>` from the
remote.

## Settings — `gh repo edit`

```sh
gh repo edit --add-topic <topic> --enable-auto-merge=true --delete-branch-on-merge=true
gh repo edit --enable-secret-scanning=true --enable-secret-scanning-push-protection=true
gh repo edit --enable-issues=true --enable-wiki=false     # optional, per project
```

## Alerts and automated fixes

```sh
gh api -X PUT repos/<owner>/<name>/vulnerability-alerts
gh api -X PUT repos/<owner>/<name>/automated-security-fixes
```

## Optional: require signed commits on `main`

```sh
gh api -X POST repos/<owner>/<name>/branches/main/protection/required_signatures
gh api repos/<owner>/<name>/branches/main/protection/required_signatures   # verify
```

## Optional: branch protection for `main`

Require a pull request (with at least one review) before merging; the dotfiles
flow already goes branch → PR. Keep it light for a solo repository.
See `gh api repos/<owner>/<name>/branches/main/protection --method PUT`.

## CI and dependencies

- `.github/workflows/ci.yml` — checkout, toolchain, tests.
- `.github/dependabot.yml` — ecosystem + schedule.
