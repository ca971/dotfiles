<!--
@file        docs/GPG.md
@description GPG verification model, keyring state, trust anchors, hardening and recovery.
@author      ca971
@license     MIT
@since       2026-12-20
@see         docs/SSH-AGENT.md, docs/GIT-CONFIG.md, docs/AI-BACKUP.md
-->

# GPG verification model

GnuPG is used to verify OpenPGP signatures, especially the GitHub web-flow
signature on merge commits. **Git commits and tags stay SSH-signed** with the
daily ed25519 key `~/.ssh/keys/id_signing_ed25519` (YubiKey for tags via `git yktag`). GPG has no personal private key here
and is not the Git signing backend.

## The original failure

`git log --show-signature` showed, on GitHub-created merges only:

```text
gpg: Signature made ... using RSA key B5690EEEBB952194
gpg: Can't check signature: No public key
```

Local commits were valid (`Good "git" signature ... ED25519 key ...`) because
Git verifies those using SSH. The GnuPG binary and agent were healthy; the
active keyring simply no longer contained GitHub's web-flow public key.
Importing the key and granting it ownertrust makes the merges verify as
`Good signature ... [ultimate]` and `git log --format=%G?` report `G`.

## Current model (2026-12-20)

- **One managed CLI:** Homebrew `gnupg` 2.5.24. GPG Suite/MacGPG2 is removed
  from `manifests/sources/Brewfile` and its `/usr/local/MacGPG2/bin` PATH
  candidate is gone. The Homebrew binary is first in the managed PATH. The
  local legacy cask can remain installed until an administrator finishes
  `brew uninstall --cask gpg-suite`; it is no longer provisioned or selected.
- **One home:** `GNUPGHOME` is `~/.local/share/gnupg` (defined in
  `definitions/env.toml`), and `~/.gnupg` is a symlink to it. Tools that ignore
  `GNUPGHOME` therefore see the same keyring.
- **No personal secret key:** `gpg --list-secret-keys` is empty and both
  `private-keys-v1.d` directories are empty. This is intentional: Git signing
  remains SSH, and there is no GPG decryption key. Do not add one without a
  separate key-lifecycle decision.
- **Public keys:** 36 public keys after consolidation: 30 existing active keys
  (mostly Node.js release signers), 4 legacy keys migrated from `~/.gnupg`
  (wallet release verifiers) and GitHub web-flow's current and historical
  keys. No private material was moved or created.
- **GitHub trust anchor:** GitHub's current RSA key
  `968479A1AFF927E37D1A566BB5690EEEBB952194`
  (`B5690EEEBB952194`, GitHub `<noreply@github.com>`) has ultimate ownertrust.
  The bundle also contains the expired predecessor
  `5DE3E0509C47EA3CF04A42D34AEE18F83AFDEB23` (`4AEE18F83AFDEB23`).
- **Recovery archive:** before changes, both homes were archived in
  `~/.local/state/dotfiles/gnupg-pre-consolidation-20261220.tar.gz`. The old
  home is also retained as
  `~/.local/state/dotfiles/legacy-gnupg-20261220/`. The old agent is stopped.

## Verify the model

```sh
gpg --version
gpg --homedir "$HOME/.gnupg" --list-keys   # follows the symlink to the XDG home
env -u GNUPGHOME gpg --list-keys           # same keyring for default-home tools
gpg --list-keys --fingerprint 968479A1AFF927E37D1A566BB5690EEEBB952194
gpg --list-secret-keys              # must show no secret keys

git log --show-signature -5
git log --merges --format='%G? %h %s' | awk '{c[$1]++} END {for (k in c) print k, c[k]}'
```

After this migration, all 14 merged GitHub commits at the time reported `G`,
as do local SSH-signed commits. `git signing-doctor --agent` remains the Git
signing health check; it does not use GPG.

## Restore the GitHub web-flow trust

The public bundle is served by GitHub over HTTPS at
<https://github.com/web-flow.gpg>. Pin the fingerprints when checking it;
do not fetch a key from an arbitrary keyserver and trust it blindly.

```sh
curl -fsSL --proto '=https' --tlsv1.2 https://github.com/web-flow.gpg -o /tmp/github-web-flow.gpg
gpg --show-keys --fingerprint /tmp/github-web-flow.gpg
gpg --import /tmp/github-web-flow.gpg
printf '%s\n' \
  '968479A1AFF927E37D1A566BB5690EEEBB952194:6:' \
  '5DE3E0509C47EA3CF04A42D34AEE18F83AFDEB23:6:' |
  gpg --import-ownertrust
gpg --check-trustdb
git log -1 --format='%G? %GS' <merge-commit>
```

To recover the other public keys, use a public export (this is not secret):

```sh
gpg --export --armor > gpg-public-keys.asc
gpg --export-ownertrust > gpg-ownertrust.txt
# on another machine:
gpg --import gpg-public-keys.asc
gpg --import-ownertrust gpg-ownertrust.txt
```

The pre-consolidation archive and old home must stay private as a belt-and-
braces cache, even though they contain no secret keys.

## Configuration

The source lives in `home/dot_local/share/private_gnupg/` and is deployed by
`just apply`.

- `gpg.conf` restores the v2 hardening and usability baseline:
  fingerprint/keygrip display, validity columns, minimal exports, modern
  cipher/digest/S2K preferences, Ed25519 default for any future key,
  `keys.openpgp.org` over HKPS, no keyserver-supplied URL, auto-retrieve,
  TOFU+PGP and minimal trust propagation.
- `gpg-agent.conf` caches a passphrase for 10 minutes (2 hours maximum) and
  refuses external caches. It deliberately does **not** set
  `enable-ssh-support`: the macOS launchd ssh-agent and the dedicated SSH
  signing key are the only SSH model.
- `dirmngr.conf` pins `hkps://keys.openpgp.org` and a 10-second connection
  timeout for key lookups.
- `use-keyboxd` is intentionally not enabled: this home uses the classic
  `pubring.kbx`. Enabling keyboxd without migrating the keyring creates an
  empty separate database and makes verification fail.
- `common.conf` is intentionally absent. GnuPG printed a warning asking for
  `use-keyboxd` in `common.conf`; that path was abandoned after the empty
  keyring was observed and the default storage was restored.

## Boundaries

- Do not enable `enable-ssh-support` in `gpg-agent.conf`; never duplicate the
  launchd SSH agent. See [SSH-AGENT.md](SSH-AGENT.md).
- Do not change `gpg.format` away from `ssh` or reroute Git commit signing to
  GPG. The dedicated SSH signing key and allowed-signers workflow remain.
- A future personal OpenPGP identity is a separate decision: it needs key
  lifecycle, expiry, revocation certificate, encrypted offline backup and an
  explicit choice about hardware. This repository currently has none.
