# Repeatable provisioning

## Two Linux VMs

Prerequisites: Ansible Core on the control machine (locally checked with
2.19.15); Python 3 at
`/usr/bin/python3`, systemd and a passwordless sudo lab account (or
`--ask-become-pass`) on both guests. Use a private/host-only network; the
demo HTTP service has no authentication and must not be internet-facing.
Open TCP 8080 only toward your lab control/proxy host if the guest firewall
blocks it. Verify SSH host keys in the usual way.

1. Copy `inventory.example.yml` to `inventory.local.yml`. Replace the
   addresses and user, verify **both** are disposable VMs, then set
   `abc_lab_disposable: true` on each. The group must contain exactly the
   two named VMs with different SSH addresses. For two local QEMU guests
   with separate forwarded ports, use the same explicit loopback address,
   distinct `ansible_port` values above 1023, and add
   `-e abc_lab_loopback_ssh=true` to the command.
2. From `29-Service-Recovery/ansible`:

   ```bash
   ansible-playbook -i inventory.local.yml site.yml -e abc_lab_apply=true
   ```

3. Run that same command again before the outage. Both recap rows should show
   `changed=0` for an unchanged baseline. The first provision starts
   the primary. Its service does not start automatically on reboot, and
   rerunning the play does not start an intentionally stopped primary.
   It installs the standby unit but does not start, stop, enable or reseed it.
   A promoted standby stays in its current state.

Baseline provisioning is not a failover/failback command.
Complete cutover checks before bringing the original
primary back into service. Unit changes on standby take effect when its
service is next started or deliberately restarted.

## Local idempotence smoke check (no root)

```bash
sandbox="$(mktemp -d /tmp/abc-recovery-ansible-XXXXXX)"
for run in 1 2; do
  ansible-playbook -i localhost, sandbox.yml -e "abc_sandbox_dir=$sandbox"
done
```

First run should stage the app and unit template, second run should show
`changed=0`. This covers application staging and rendering only, not
SSH, guest systemd, recovery cutover or VM networking.
