# Two-machine Linux lab

Use **one profile at a time** on fresh, dedicated Rocky Linux 9 VMs. The controller
runs Ansible from Linux. With an 8 GB laptop, start with the recovery tests on a
single Linux system. Use a larger runner for the two-VM tests if the host is short
of memory. No AWS account is needed.

## Local checks

From the repository root, run `bash lab.sh test`. This uses Python 3.9+, Bash,
GNU tar and gzip, creates temporary files and validates evidence references. The
legacy `run-all-tests.sh` exercises system paths and is a separate lab procedure.

## Prepare the controller

Use Python 3.12, OpenSSH and a trusted management network. The following commands
install the versions used by CI and list the plays and target hosts without
connecting to any of them.

```bash
python3.12 -m venv ~/.venvs/abc
source ~/.venvs/abc/bin/activate
pip install ansible-core==2.18.12
ansible-galaxy collection install -r 13-Ansible-Automation/requirements.yml
cp 13-Ansible-Automation/lab.example.ini ~/abc-lab.ini
bash lab.sh pair ~/abc-lab.ini
bash lab.sh identity ~/abc-lab.ini
```

Replace the sample hostnames, addresses and interface names in your copy. Remove
the groups for the unused profile. Keep private inventories outside Git. Configure
SSH key access as an existing sysadmin account with passwordless sudo. Verify the
host key fingerprints out of band and connect once with SSH from the controller.
Keep console access and a clean VM snapshot. To undo a deployment, revert both VMs
to those snapshots. These plays install packages and replace service settings.

### Pair profile

Use two hosts on the same private subnet with unique static IPs and one unused,
reserved VIP outside DHCP. Set the interface per host and match the subnet prefix.
Limit ha_client_cidr to the trusted test subnet including the controller. Allow
VRRP protocol 112 between peers. The default profile uses VRID 82, ports 80 and
8080 and the default firewalld zone. Use a LAN that allows address movement.

```bash
bash lab.sh pair ~/abc-lab.ini --apply
```

This applies the module 13 baseline one host at a time, restarts SSH with key-only
access, checks the new connection, installs the backup timer and configures
[HAProxy and Keepalived](17-High-Availability/pair/). It writes a test homepage,
updates firewall rules and enables the SELinux haproxy_connect_any boolean. Each
VM tracks its own HAProxy process through Keepalived. Loss of the process
relinquishes the VIP. HTTP status is verified separately by the controller. This profile does not deploy every independent
exercise in the 28-module repository.

For acceptance, request the VIP from the controller, inspect `ip -4 addr` on
both hosts, stop HAProxy on the current owner and verify the peer alone holds
the VIP and answers HTTP. Restart the service and verify ownership again.
Check `systemctl list-timers abc-backup.timer` and run the
[restore drill](06-Backup-Recovery/). Keep network snapshots for rollback.
The namespace test uses a local HTTP probe because namespaces share a process table. The VM test checks the actual process tracker by stopping and restarting HAProxy.

### Identity profile

Use **separate**, clean machines for the FreeIPA server and client. Avoid reusing
the standalone 389ds or HA machines. Allocate at least 3 GiB to the server.
Set matching FQDNs, forward and reverse DNS, synchronized clocks, and reachable
Rocky package repositories. The role uses external DNS and the integrated CA.
The inventory defines ipaserver_domain and the uppercase ipaserver_realm.

```bash
export IPA_VAULT="$HOME/abc-ipa.vault"
ansible-vault create "$IPA_VAULT"
# Inside the vault editor, define ipaadmin_password and ipadm_password
# as different strong YAML strings of at least 12 characters.
bash lab.sh identity ~/abc-lab.ini --apply
```

The play [installs FreeIPA](19-Identity-FreeIPA/cluster.yml), creates the
unprivileged labcheck identity, enrolls the client, resolves labcheck through
SSSD and obtains a host Kerberos ticket in an isolated temporary cache. The test
account has no interactive password. Keep the vault password off the command line.

## Test boundaries

See [the workflow](.github/workflows/ci.yml) for current checks. Each VM run uses
a fresh disk and temporary credentials. [Terraform](27-Terraform/) is tested
separately with a real local lifecycle and a simulated AWS provider. Historical
screenshots document their original environments. They do not certify later code.
