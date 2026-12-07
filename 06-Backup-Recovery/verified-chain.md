# Runbook: verified incremental recovery

**Scenario:** A site directory was lost after a full backup and subsequent
changes. Recover to a clean path without touching the original and make the
operation reproducible for the next operator.

## Run the exercise

Use a regular account with Bash, GNU tar, gzip, GNU coreutils, Findutils and
util-linux installed. Run this on a disposable lab VM or checkout. No root,
existing disks, cloud account or public endpoint is required.

```bash
bash tests/backup-chain-smoke.sh
```

For a manual exercise:

```bash
lab="$(mktemp -d)"
tool=06-Backup-Recovery/scripts/chain-backup.sh
mkdir "$lab/site"
printf 'release 1\n' > "$lab/site/index.html"
bash "$tool" full "$lab/site" "$lab/store"
sleep 1
printf 'release 2\n' > "$lab/site/index.html"
bash "$tool" inc "$lab/site" "$lab/store"
bash "$tool" verify "$lab/recovered" "$lab/store"
diff -r "$lab/site" "$lab/recovered"
```

## Restore decision and checks

1. **Quiesce the data source before backup.** This tool is for a readable
   directory, not a live database or a consistent file-system snapshot.
2. **Keep the store private and separate.** Each backup publishes a new HEAD
   only after archive creation, readability check, checksum and chain
   metadata are complete. Retain the whole referenced chain, not just the
   latest archive. Begin with a fresh store when migrating from legacy
   scripts; the archive formats are not interchangeable.
3. **Restore from a trusted store only.** SHA-256 validates accidental
   corruption; it is not a signature and cannot detect a rewritten archive
   plus rewritten checksum. Extraction replays the full chain in order inside
   a fresh staging directory on the destination filesystem. A missing or
   corrupt archive aborts without publishing a partial restore. Never supply
   the live service directory as the restore destination.
4. **Validate against the incident.** Check representative data and service
   health before a separate, approved cutover. Record backup age (potential
   data loss), full recovery and validation time, and any differences. The
   exercise tests file contents and deletions, not Linux owners, ACLs, xattrs,
   SELinux labels, encryption or service readiness. Reported replay time is
   not a production recovery-time guarantee.
5. **On failure:** leave the active data in place, inspect the first rejected
   archive or lock condition, recover a complete chain from a known-good
   external copy, and repeat verification. Do not edit chain files to bypass
   verification. Previous generations are kept; no automatic pruning or
   off-site transfer is performed. Atomic renames protect against partial
   publication by the process, not every power-loss or storage failure.

The legacy `restore-drill.sh` remains available to inspect and extract one
historical archive. Its success message is **not** proof that a full backup
and all incrementals can be replayed together.
