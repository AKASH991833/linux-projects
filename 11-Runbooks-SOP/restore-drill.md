# SOP: Monthly restore drill (1st of month)

1. Run the drill on Server-02:

   ```bash
   sudo /opt/abc-scripts/restore-drill.sh
   ```

2. Read the output: it must end with `DRILL PASSED` and a file count.
3. Spot-open one restored file and read it with your eyes.
4. Delete the drill directory: `rm -rf /tmp/restore-drill/<date>`
5. Record the result in the drill log (date, archive tested, files, name).

If the drill FAILS: the backup is broken, not the drill. Fix the backup
path first ([Ticket 11](../08-Real-Scenarios/11-backup-failure.md)), rerun
the drill the same day, and treat every restore request as urgent until it
passes.

**You know it worked when:** DRILL PASSED plus one file you opened and read.
