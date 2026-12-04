#!/usr/bin/env bash
# GNU tar disaster recovery lab: immutable generations with hash verification.
set -euo pipefail
umask 077
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
usage() { die 'Usage: chain-backup.sh {full|inc} SOURCE STORE | verify RESTORE_DIR STORE'; }
[[ $# == 3 ]] || usage
mode=$1 target=$2 store=$3
[[ $mode == full || $mode == inc || $mode == verify ]] || usage
for cmd in tar gzip flock sha256sum realpath; do
  command -v "$cmd" >/dev/null || die "missing prerequisite: $cmd"
done
tar_version=$(tar --version)
[[ $tar_version == *'GNU tar'* ]] || die 'GNU tar is required'
[[ $EUID != 0 ]] || die 'run as an unprivileged lab user'
[[ -n $target && -n $store ]] || usage
[[ $mode != verify || ! -L $target ]] || die 'restore destination is a symlink'
store=$(realpath -m -- "$store")
target=$(realpath -m -- "$target")
# Neither working tree may contain the other.
[[ $target != / && $store != / && $target != "$store" &&
   $target != "$store/"* && $store != "$target/"* ]] || die 'source/restore and store must be separate'
cleanup_path=''
cleanup_head=''
cleanup() {
  if [[ -n $cleanup_path ]]; then rm -rf -- "$cleanup_path"; fi
  if [[ -n $cleanup_head ]]; then rm -f -- "$cleanup_head"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
valid_id() { [[ $1 =~ ^entry\.[[:alnum:]]{12}$ ]]; }
read_head() {
  [[ -f $store/HEAD ]] || die 'no committed backup; run full first'
  IFS= read -r head < "$store/HEAD" || die 'unreadable HEAD'
  valid_id "$head" && [[ -d $store/$head ]] || die 'invalid or missing HEAD entry'
}
[[ $mode != verify || -d $store ]] || die 'backup store does not exist'
mkdir -p -- "$store"
exec 9>"$store/.lock"
flock -n 9 || die 'backup store is busy; retry later'

if [[ $mode == verify ]]; then
  read_head
  [[ ! -e $target ]] || die 'restore destination already exists'
  parent=$(dirname -- "$target")
  [[ -d $parent ]] || die 'restore parent must already exist'
  cleanup_path=$(mktemp -d -- "$parent/.restore.XXXXXXXXXXXX")
  mapfile -t entries < "$store/$head/chain"
  (( ${#entries[@]} > 0 )) || die 'empty chain'
  [[ ${entries[-1]} == "$head" ]] || die 'chain does not end at HEAD'
  expected_prefix=''
  SECONDS=0
  for entry in "${entries[@]}"; do
    valid_id "$entry" || die 'invalid chain entry'
    dir=$store/$entry
    [[ -f $dir/chain && -f $dir/archive.tar.gz ]] || die "missing chain entry: $entry"
    expected_prefix+="$entry"$'\n'
    # The suffix prevents command substitution from trimming trailing newlines.
    actual_prefix=$(cat -- "$dir/chain"; printf .)
    if [[ $actual_prefix != "$expected_prefix." ]]; then
      die "out-of-order or incomplete chain: $entry"
    fi
    IFS= read -r sum < "$dir/archive.sha256" || die "missing checksum: $entry"
    [[ $sum =~ ^[a-f0-9]{64}[[:space:]][[:space:]]archive\.tar\.gz$ ]] || die "invalid checksum entry: $entry"
    (cd "$dir" && printf '%s\n' "$sum" | sha256sum --check --status) || die "hash mismatch: $entry"
    tar --extract --gzip --listed-incremental=/dev/null --no-same-owner --no-same-permissions \
        --file="$dir/archive.tar.gz" --directory="$cleanup_path"
  done
  mv -T --no-clobber -- "$cleanup_path" "$target"
  [[ ! -e $cleanup_path ]] || die 'restore destination appeared while verifying'
  cleanup_path=''
  printf 'VERIFY PASS: replayed %s archive(s) in %ss\n' "${#entries[@]}" "$SECONDS"
  exit 0
fi

[[ -d $target ]] || die 'backup source must be an existing directory'
if [[ $mode == inc ]]; then
  read_head
  IFS= read -r original < "$store/$head/source" || die 'missing source metadata'
  [[ $original == "$target" ]] || die 'source differs from committed full backup'
fi
[[ $target != *$'\n'* ]] || die 'newline in source path is not supported'
cleanup_path=$(mktemp -d -- "$store/entry.XXXXXXXXXXXX")
entry=${cleanup_path##*/}
if [[ $mode == inc ]]; then
  cp -- "$store/$head/snapshot" "$cleanup_path/snapshot"
  cp -- "$store/$head/chain" "$cleanup_path/chain"
fi
tar --create --gzip --file="$cleanup_path/archive.tar.gz" \
    --listed-incremental="$cleanup_path/snapshot" --one-file-system --directory="$target" .
tar --list --file="$cleanup_path/archive.tar.gz" >/dev/null
(cd "$cleanup_path" && sha256sum archive.tar.gz > archive.sha256)
printf '%s\n' "$target" > "$cleanup_path/source"
printf '%s\n' "$entry" >> "$cleanup_path/chain"
cleanup_head=$(mktemp -- "$store/.head.XXXXXXXXXXXX")
printf '%s\n' "$entry" > "$cleanup_head"
# Keep the entry before publishing HEAD. A crash here can leave an orphan, not a bad HEAD.
cleanup_path=''
mv -T -- "$cleanup_head" "$store/HEAD"
cleanup_head=''
printf 'BACKUP PASS: %s archive committed\n' "$mode"
