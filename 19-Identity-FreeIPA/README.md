# 19 — Centralized Identity: 389ds LDAP + SSSD across both VMs

The [FreeIPA profile](../LAB.md) deploys a full server and an enrolled client on dedicated Rocky 9 machines. The lightweight LDAP exercise below remains available for smaller VMs.

Roadmap item 7 of the advanced series. Real, cross-machine: the RHEL 9.8 VM
runs the directory, the Ubuntu VM resolves and authenticates users from it.

## Honest scoping (what and why)

- **FreeIPA**: the "right" enterprise answer, but `ipa-server-install` needs
  ~2GB+ RAM plus DNS — the t2.micro practice VM has 1GB total. Rather than
  fake it, this section runs the directory layer that FreeIPA itself is built
  on: **389 Directory Server**, with the same concepts (suffix, OUs, posix
  users/groups, bind auth). README-level notes below map each piece to its
  FreeIPA equivalent.
- **RHEL 9 note:** `openldap-servers` was removed from RHEL 9; 389-ds-base
  is the supported LDAP server. Good interview fact.
- **Transport:** SG is read-only, so the Ubuntu client reaches LDAP through a
  reverse SSH tunnel (127.0.0.1:3389 -> RHEL :389), same pattern as
  16-Central-Logging. In a real network this is ldaps://636 direct.

## What is verified live (2026-11-28)

- 389ds instance `slapd-abc`, suffix dc=abc,dc=local, OUs people/groups,
  caches shrunk for 1GB RAM (raw/43).
- Users akash.dev (uid 10001) + intern.one (uid 10002), groups admins/devs
  with members; user bind auth verified with ldapwhoami (raw/43).
- **Ubuntu VM**: `id akash.dev` returns uid=10001 gid=10001(admins)
  groups=admins,devs; `getent group devs` lists both members — full NSS via
  SSSD over the tunnel (raw/44).
- SELinux stayed Enforcing: the tunnel's channel to port 389 was denied
  (ldap_port_t), fixed by bumping the custom module to v1.2 (raw/45).

## Files

- `abc-ds.inf` — dscreate instance definition (small, lab-sized)
- `abc-people.ldif` — OUs, two posix users, two posix groups with members
- `sssd.conf` — Ubuntu client config (ldap provider, bind DN, cache creds)
- `logtunnel.te` — SELinux module v1.2 (also in 16-Central-Logging/)

Lab passwords are redacted in this repo; set them at deploy time.

## FreeIPA mapping (for interviews)

389ds here ≈ FreeIPA's directory; SSSD config here ≈ what `ipa-client-install`
writes; what FreeIPA adds on top: Kerberos KDC, CA + certificates, DNS,
HBAC/sudo rules, and the web UI — which is exactly why it wants 2GB+.
