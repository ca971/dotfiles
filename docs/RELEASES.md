<!--
@file        docs/RELEASES.md
@description Signed release procedure, versioning and generated notes.
@author      ca971
@license     MIT
@since       2027-01-02
@see         CHANGELOG.md, docs/WORKFLOW.md, docs/GIT-HOOKS.md
-->

# Releases

Dotfiles releases are SSH-signed annotated tags on `main`, published as GitHub
releases with generated notes.

## Versioning

Use semantic-ish calendar versions for the dotfiles CLI/contract:

- `vMAJOR.MINOR.PATCH` (for example `v3.3.0`);
- optional pre-release suffix (`v3.3.0-rc.1`).

The `dot` CLI version and `CHANGELOG.md` should describe the same release.

## Release procedure

1. Land all changes through a PR; `main` must be clean and CI/macOS green.
2. Confirm `git signing-doctor --agent` is healthy and the signing key is
   loaded with `git signing-load` if needed.
3. Preview the release:

   ```sh
   just release --tag v3.3.0 --dry-run
   ```

4. Create and push the signed tag:

   ```sh
   just release --tag v3.3.0
   ```

The script refuses a dirty tree, a non-main branch, an invalid tag, a local or
remote duplicate tag, or a repository without `origin`. It creates `git tag -s`
(SSH-signed) and pushes the tag over SSH. It does not create the GitHub
release itself: the `Release` workflow is the single publisher, so there is no
race between the script and CI and the release is always created after the
workflow's independent signature verification.

The `Release` GitHub workflow runs on `v*` tag pushes: it verifies the SSH
signature against the repository's public
`home/private_dot_ssh/private_allowed_signers` before publishing the GitHub
release. A tag signed with an untrusted key fails the workflow.

The first signed release is `v3.3.0` (2027-01-02), published by the
`Release` workflow from tag `9ae4136`.

## Verification

- `git tag -v v3.3.0` must show a good signature with the configured allowed
  signers.
- `git ls-remote --tags origin` must show the tag.
- `gh release view v3.3.0` must show the release and generated notes after the
  `Release` workflow has completed.
- The repository's `.githooks.conf` enables `verify_signatures = true` for
  pre-push, so unsigned commits are rejected on future pushes.
