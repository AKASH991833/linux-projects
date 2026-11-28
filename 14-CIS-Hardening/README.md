# 14 — CIS Benchmark Hardening (OpenSCAP) on RHEL 9.8

Roadmap item 2 of the advanced series. Run for real on the AWS RHEL 9.8
practice VM (t2.micro, i-0eb6a7967b6126df9) on 2026-11-28.

## What this does

Scans the server against the **CIS Benchmark for RHEL 9, Level 1 - Server**
profile with OpenSCAP + the SCAP Security Guide (SSG), applies a set of
targeted, rollback-safe fixes, and rescans to verify each fix. This is the
standard "scan → remediate → rescan" loop used in real compliance work.

## Commands used

```bash
sudo dnf install -y openscap-scanner scap-security-guide
ls /usr/share/xml/scap/ssg/content/ssg-rhel9-ds.xml

# Baseline scan (~3-4 min on t2.micro, ~19 MB results XML)
sudo oscap xccdf eval --profile xccdf_org.ssgproject.content_profile_cis \
  --results /tmp/oscap-results.xml --report /tmp/oscap-report.html \
  /usr/share/xml/scap/ssg/content/ssg-rhel9-ds.xml

# Rescan after fixes (same command, new output files)
# Fetch report locally:
scp -i key.pem ec2-user@IP:/tmp/oscap-report.html .
```

## Real results

| | score | pass | fail | N/A |
|---|---|---|---|---|
| Baseline | **61.25** | 178 | 189 | 34 |
| After fixes | **62.25** | 185 | 182 | 34 |

## Fixes applied (all verified passing in the rescan)

1. **AIDE** (file integrity): `dnf install aide`, `aide --init`, promote the
   new DB into place, plus `/etc/cron.d/aide` → `0 3 * * * root /usr/sbin/aide --check`.
   Flips 3 CIS rules: Install AIDE, Build and Test AIDE Database,
   Configure Periodic Execution of AIDE.
2. **sudo hardening**: `/etc/sudoers.d/90-cis-hardening` with
   `Defaults use_pty` and `Defaults logfile="/var/log/sudo.log"`. 2 rules.
3. **CIS-format login banners**: /etc/issue, /etc/issue.net, /etc/motd with
   the approved warning text. Flips the banner rules.
4. **SSH warning banner**: repo's sshd_config used `Banner /etc/ssh/banner.txt`;
   CIS checks the remote-banner rule against /etc/issue.net. Fixed the template
   to `Banner /etc/issue.net` in all three copies (05-Security, 07, 13 roles) —
   rule `sshd_enable_warning_banner_net` re-checked: **pass**. (Finding #6.)

## Intentionally NOT applied (documented exclusions)

- **PAM faillock / pwhistory** — lockout risk on a VM with no console access.
- **sudo NOPASSWD removal rules** — would break ec2-user automation on this box.
- **Separate /tmp, /var, /home partitions** — impossible on a single-EBS t2.micro.
- **Custom crypto policy** — RHEL 9 DEFAULT policy already passes; FUTURE breaks clients.
- Remaining fails are mostly auditd kernel args, partitioning, and rules that
  need a reboot or console — recorded for a future maintenance window.

## Evidence

- `RHEL-Test/raw/28-oscap-cis-baseline.txt` — baseline score + top failures
- `RHEL-Test/raw/29-cis-fixes-applied.txt` — exact remediations applied
- `RHEL-Test/raw/30-cis-rescan.txt` — rescan score + fixed rules now passing
- Full HTML report and results XML kept on the VM (/tmp/oscap-report.html).

## Rollback

```bash
sudo rm /etc/sudoers.d/90-cis-hardening /etc/cron.d/aide
sudo dnf remove aide
# restore banner files from backup if needed
```
