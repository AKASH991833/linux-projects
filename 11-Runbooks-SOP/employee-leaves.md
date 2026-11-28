# SOP: Employee leaves

1. Confirm the last working day with HR (do not act early).
2. Run the standard offboard:

   ```bash
   sudo ~/linux-projects/07-Automation-Monitoring/scripts/user-offboard.sh <username>
   ```

   It locks the account, ends sessions, removes sudo, archives the home
   directory to /backup/leaved-users/ and deletes the account.

3. Remove their SSH key material stays archived inside the home backup.
4. Rotate any shared passwords they knew (Samba share, wifi, vendor portals).
5. Keep the archive 90 days, then delete per data policy.

**You know it worked when:** `id <username>` says no such user, the archive
file exists in /backup/leaved-users/, and a shared-password rotation list is
ticked off.
