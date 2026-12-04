#!/usr/bin/env bash
# Non-root integration test. Never touches system paths.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
backup="$root/06-Backup-Recovery/scripts/chain-backup.sh"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export LC_ALL=C
printf 'Backup-chain integration | %s | %s UTC\n' "$(uname -m)" "$(date -u +'%F %T')"
grep '^PRETTY_NAME=' /etc/os-release
tar_version=$(tar --version)
printf '%s\n' "${tar_version%%$'\n'*}"
src="$work/source with spaces" store="$work/store"
mkdir -p "$src/nested"
printf 'keep\n' > "$src/nested/keep"
printf 'will be removed\n' > "$src/remove"
printf 'before\n' > "$src/change"
reject() {
  local needle=$1
  shift
  if "$@" >"$work/error" 2>&1; then echo "unexpected success: $needle"; exit 1; fi
  grep -Fq -- "$needle" "$work/error"
  printf 'PASS: rejected %s\n' "$needle"
}
reject 'no committed backup' bash "$backup" inc "$src" "$store"
reject 'must be separate' bash "$backup" full "$src" "$src/inside"
bash "$backup" full "$src" "$store"
# Ensure unambiguous metadata changes even on second-granularity filesystems.
sleep 1
printf 'after first increment\n' > "$src/change"
rm -- "$src/remove"
printf 'new\n' > "$src/nested/new file"
bash "$backup" inc "$src" "$store"
sleep 1
printf 'after second increment\n' > "$src/change"
bash "$backup" inc "$src" "$store"
cp -- "$store/HEAD" "$work/head-before"
(
  exec 8>"$store/.lock"
  flock -n 8
  reject 'store is busy' bash "$backup" inc "$src" "$store"
)
chmod 000 "$src/nested/keep"
trap 'chmod u+r "$src/nested/keep" 2>/dev/null || true; rm -rf -- "$work"' EXIT
reject 'Permission denied' bash "$backup" full "$src" "$store"
chmod u+r "$src/nested/keep"
mkdir -- "$work/other"
reject 'source differs' bash "$backup" inc "$work/other" "$store"
[[ $(cat "$work/head-before") == "$(cat "$store/HEAD")" ]]
printf 'PASS: rejected backup left HEAD unchanged\n'
tree_manifest() (
  cd -- "$1"
  find . -type d -print | sort
  find . -type f -exec sha256sum -- {} + | sort
)
compare_trees() {
  local left right
  left=$(tree_manifest "$1")
  right=$(tree_manifest "$2")
  [[ $left == "$right" ]]
  if command -v diff >/dev/null; then diff -r -- "$1" "$2"; fi
}
bash "$backup" verify "$work/restored" "$store"
compare_trees "$src" "$work/restored"
[[ ! -e $work/restored/remove ]]
printf 'PASS: full + two incrementals match fixture paths and SHA-256 hashes; deletion preserved\n'
reject 'already exists' bash "$backup" verify "$work/restored" "$store"
ln -s -- "$work/not-created" "$work/symlink"
reject 'destination is a symlink' bash "$backup" verify "$work/symlink" "$store"
[[ ! -e $work/not-created ]]
first=$(head -n1 "$store/$(cat "$store/HEAD")/chain")
mv -- "$store/$first" "$work/saved-entry"
reject 'missing chain entry' bash "$backup" verify "$work/missing" "$store"
[[ ! -e $work/missing ]]
mv -- "$work/saved-entry" "$store/$first"
head_id=$(cat "$store/HEAD")
printf 'damaged\n' >> "$store/$head_id/archive.tar.gz"
reject 'hash mismatch' bash "$backup" verify "$work/corrupt" "$store"
[[ ! -e $work/corrupt ]]
printf 'PASS: failed restores did not publish partial data\n'
bash "$backup" full "$src" "$store"
bash "$backup" verify "$work/new-full" "$store"
compare_trees "$src" "$work/new-full"
printf 'PASS: a new full resets the active chain\n'
printf 'RESULT: PASS\n'
