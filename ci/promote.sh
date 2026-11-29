#!/usr/bin/bash
# Promote a channel: copy the exact signed packages from one channel to a more
# stable one. Nothing is rebuilt; only the database is regenerated and signed.
#
#   ci/promote.sh <from> <to> <workdir>      then: ci/publish.sh <to> <workdir>/repo
. "$(dirname "$0")/lib.sh"
from=${1:?from}; to=${2:?to}; work=$(realpath -m "${3:?workdir}")
case "$from>$to" in
  'dev>testing'|'testing>stable') ;;
  *) die "can only promote dev to testing, or testing to stable" ;;
esac
[[ $(<"$GNUPGHOME/photon-ephemeral") == 0 ]] || die "refusing to promote with a throwaway key"
rm -rf "$work"; mkdir -p "$work/pkgs"
msg "Downloading packages from $(repo_tag "$from")"
gh release download "$(repo_tag "$from")" --dir "$work/pkgs" --pattern '*.pkg.tar.zst' --pattern '*.pkg.tar.zst.sig'
"$ROOT/ci/make-repo.sh" "$to" "$work/pkgs" "$work/repo"
