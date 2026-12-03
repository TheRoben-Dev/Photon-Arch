#!/usr/bin/bash
# Upload a repository directory (from make-repo.sh) to its channel's release.
#
#   ci/publish.sh <channel> <repo dir>
#
# Needs the gh CLI with GH_TOKEN and GH_REPO set. Packages go up first and the
# database last, so a client never sees a database that names a missing file.
# Assets that are no longer part of the repository are removed afterwards.
set -euo pipefail
channel=${1:?channel}; dir=${2:?repo dir}
case $channel in
  stable) repo=photon; title="Package repository: stable"; flags=() ;;
  testing) repo=photon-testing; title="Package repository: testing"; flags=(--prerelease) ;;
  dev) repo=photon-dev; title="Package repository: dev"; flags=(--prerelease) ;;
  *) echo "unknown channel '$channel'" >&2; exit 2 ;;
esac
tag=repo-$channel
notes="pacman repository \`[$repo]\` for Photon Orchestrator. Assets are replaced on every publish; this is not a versioned release. See docs/testing.md."

if ! gh release view "$tag" >/dev/null 2>&1; then
  echo "==> Creating release $tag"
  gh release create "$tag" --title "$title" --notes "$notes" --latest=false "${flags[@]}"
fi

cd "$dir"
shopt -s nullglob
first=(*.pkg.tar.zst *.pkg.tar.zst.sig photon.gpg photon-bootstrap.sh)
last=("$repo.files" "$repo.files.sig" "$repo.db.sig" "$repo.db")
# GitHub's upload endpoint fails now and then (seen: HTTP 404 on one asset in
# the middle of a run, 2026-11-30). An upload replaces assets by name, so
# running it again is safe; the database still only goes up after every
# package did.
upload() {
  local try
  for try in 1 2 3 4; do
    gh release upload "$tag" "$@" --clobber && return 0
    echo "upload failed (attempt $try of 4)" >&2
    sleep $((try * 20))
  done
  return 1
}
echo "==> Uploading ${#first[@]} package files"
upload "${first[@]}"
echo "==> Uploading the database"
upload "${last[@]}"

echo "==> Removing stale assets"
mapfile -t remote < <(gh release view "$tag" --json assets --jq '.assets[].name')
for name in "${remote[@]}"; do
  [[ -e $name ]] || { echo "delete $name"; gh release delete-asset "$tag" "$name" --yes; }
done
echo "==> Published $channel"
