#!/usr/bin/bash
# Prepare the signing key and generate the keyring package's key files.
#
# With PHOTON_GPG_PRIVATE_KEY set (ASCII-armored secret key, optionally with
# PHOTON_GPG_PASSPHRASE) the real key is imported. Without it a throwaway key
# is generated: good for building and testing, never for publishing.
#
# Needs GNUPGHOME to be set by the caller. Writes:
#   packages/photon-keyring/{photon.gpg,photon-trusted,photon-revoked}
#   $GNUPGHOME/photon-fpr        fingerprint of the signing key
#   $GNUPGHOME/photon-ephemeral  "1" for a throwaway key, else "0"
. "$(dirname "$0")/lib.sh"

: "${GNUPGHOME:?set GNUPGHOME to a private directory}"
install -d -m 700 "$GNUPGHOME"
printf 'allow-preset-passphrase\n' > "$GNUPGHOME/gpg-agent.conf"
gpgconf --kill gpg-agent >/dev/null 2>&1 || true

ephemeral=0
if [[ -n ${PHOTON_GPG_PRIVATE_KEY:-} ]]; then
  msg "Importing the signing key from the environment"
  printf '%s\n' "$PHOTON_GPG_PRIVATE_KEY" | gpg --batch --quiet --import
else
  msg "No signing key provided: generating a throwaway key (nothing will be published)"
  ephemeral=1
  gpg --batch --quiet --passphrase '' --quick-generate-key \
    'Photon Orchestrator CI (throwaway, do not trust)' ed25519 sign 2d
fi

mapfile -t secret_fprs < <(gpg --batch --list-secret-keys --with-colons | awk -F: '$1=="sec"{want=1} $1=="fpr"&&want{print $10; want=0}')
[[ ${#secret_fprs[@]} -eq 1 ]] || die "expected exactly one secret key, found ${#secret_fprs[@]}"
fpr=${secret_fprs[0]}

if [[ -n ${PHOTON_GPG_PASSPHRASE:-} ]]; then
  preset=$(gpgconf --list-dirs libexecdir)/gpg-preset-passphrase
  gpg-connect-agent /bye >/dev/null
  while read -r grip; do
    printf '%s' "$PHOTON_GPG_PASSPHRASE" | "$preset" --preset "$grip"
  done < <(gpg --batch --list-secret-keys --with-keygrip --with-colons | awk -F: '$1=="grp"{print $10}')
fi

# Prove the key can sign without a prompt before anything depends on it.
echo test | gpg --batch --yes --local-user "$fpr" --detach-sign -o /dev/null

msg "Generating keyring files"
kr=$ROOT/packages/photon-keyring
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
gpg --batch --export "$fpr" > "$tmp/signing.gpg"
pub() { gpg --batch --quiet --no-default-keyring --homedir "$tmp/home" "$@"; }
install -d -m 700 "$tmp/home"
pub --import "$tmp/signing.gpg"
shopt -s nullglob
for extra in "$kr"/keys/*.asc; do
  pub --import "$extra"
done
shopt -u nullglob
pub --armor --export > "$kr/photon.gpg"
pub --list-keys --with-colons | awk -F: '$1=="pub"{want=1} $1=="fpr"&&want{print $10":4:"; want=0}' > "$kr/photon-trusted"
grep -E '^[0-9A-Fa-f]{40}$' "$kr/revoked" > "$kr/photon-revoked" || true
# A revoked key must not also be trusted.
if [[ -s $kr/photon-revoked ]]; then
  grep -v -i -F -f "$kr/photon-revoked" "$kr/photon-trusted" > "$tmp/trusted" || true
  cp "$tmp/trusted" "$kr/photon-trusted"
fi
grep -q "^$fpr:4:" "$kr/photon-trusted" || die "the signing key $fpr is listed as revoked"

printf '%s\n' "$fpr" > "$GNUPGHOME/photon-fpr"
printf '%s\n' "$ephemeral" > "$GNUPGHOME/photon-ephemeral"
echo "Signing key: $fpr (throwaway: $ephemeral)"
echo "Trusted keys:"; cat "$kr/photon-trusted"
