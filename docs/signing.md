# Package signing

Every package and every repository database is signed. pacman refuses anything from the Photon repos that is unsigned or signed by an unknown key (`SigLevel = Required`).

## Where the key lives

- The **private key** exists in two places only: Roben's own machine (and backup), and the GitHub Actions secret `PHOTON_GPG_PRIVATE_KEY`. It is never committed, pasted into chat, or written to build artifacts.
- The **public key** is exported by CI into the `photon-keyring` package and into each channel's release as `photon.gpg`.

Without the secret, CI generates a throwaway key for each run. Those runs build and test everything but cannot publish.

## One-time setup (Roben)

On a machine with GnuPG (the Mac works: `brew install gnupg`):

```sh
# 1. Create a signing-only key. Choose a passphrase when asked.
gpg --quick-generate-key "Photon Orchestrator Packages <packages@photon.invalid>" ed25519 sign 3y

# 2. Show the fingerprint and note it down.
gpg --list-secret-keys --with-fingerprint "Photon Orchestrator Packages"

# 3. Export the private key to a file, to paste into the GitHub secret.
gpg --armor --export-secret-keys "Photon Orchestrator Packages" > photon-private.asc
```

Then in the repository on GitHub, under Settings → Secrets and variables → Actions, add:

| Secret | Value |
|---|---|
| `PHOTON_GPG_PRIVATE_KEY` | The whole content of `photon-private.asc` |
| `PHOTON_GPG_PASSPHRASE` | The passphrase from step 1 |

Delete `photon-private.asc` afterwards, and keep a backup of the key somewhere offline (for example an encrypted USB stick). If the key is lost, installed systems need a manual step to trust a new one.

The fingerprint goes into the table below, so the bootstrap script's prompt can be checked against it. Done on 2026-11-29.

**Expiry.** The key expires on 2029-11-28. pacman rejects packages signed by an expired key, so extend it well before then: run `gpg --quick-set-expire FC7FBE5CBBD85E00918DF3793CE1B40D68E59F28 3y` on the machine that holds the key, export the private key again, replace the `PHOTON_GPG_PRIVATE_KEY` secret, and publish. The next `photon-keyring` update carries the new expiry to installed systems, so it must reach them while the old expiry is still in the future.

## Current keys

| Fingerprint | Since | Status |
|---|---|---|
| `FC7F BE5C BBD8 5E00 918D  F379 3CE1 B40D 68E5 9F28` | 2026-11-29 | Active. ed25519, expires 2029-11-28. User ID `Photon Orchestrator Packages <packages@photon.invalid>` |

## Rotation and revocation

Both happen through normal updates of `photon-keyring`.

**Rotate** (planned, old key still safe):
1. Generate the new key. Commit its **public** key as `packages/photon-keyring/keys/<name>.asc`.
2. Publish and promote that through to stable while CI still signs with the old key. Installed systems now trust both.
3. Replace the Actions secret with the new private key. From here CI signs with the new key.
4. Commit the old public key to `keys/` too if packages signed by it should stay installable, or go to revocation.

**Revoke** (key compromised or retired):
1. Add the 40-character fingerprint to `packages/photon-keyring/revoked`.
2. Publish. `pacman-key --populate photon` disables that key on every system at the next update.

A revoked key cannot be the active signing key; CI stops if it is.

## Notes

- The keyring's three key files are generated at build time from the signing key plus `keys/` and `revoked`, so they have no fixed checksum in the PKGBUILD. This is the one exception to the rule that sources are pinned.
- The first trust step on a new machine is manual by nature: `photon-bootstrap.sh` shows the fingerprint and asks. After that, key changes arrive signed by a key the system already trusts.
