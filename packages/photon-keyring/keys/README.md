# Extra keys

Public keys (`*.asc`, ASCII-armored) placed here are added to the keyring next to the key CI signs with. Use this for key rotation: commit the new public key here one release before CI switches to it.

`../revoked` lists fingerprints (one per line, 40 hex characters) that `pacman-key --populate photon` disables. Never put private keys here.
