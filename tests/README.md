# Verification report: GNU tar disaster-recovery lab

**Result: 9/9 PASS for the file-level recovery regression, on x86-64.**
Captured 4 December 2026 UTC. Native testing took place on Debian 13; the
other runs used the identified distribution userlands in isolated root
filesystems sharing the host kernel. No paid runner, separate AWS instance,
subscription, elevated host access or production service was used.

| Environment | Test scope | Status | Evidence |
| --- | --- | --- | --- |
| Debian 13 | Native lab host | PASS | [Raw log](evidence/debian-13-native.txt) · [Screenshot](evidence/debian-13-native.png) |
| Debian 12 | Docker Official Image rootfs | PASS | [Raw log](evidence/debian-12.txt) · [Screenshot](evidence/debian-12.png) |
| Ubuntu 24.04 LTS | Docker Official Image rootfs | PASS | [Raw log](evidence/ubuntu-24.04.txt) · [Screenshot](evidence/ubuntu-24.04.png) |
| Rocky Linux 9 | Docker Official Image rootfs | PASS | [Raw log](evidence/rocky-9.txt) · [Screenshot](evidence/rocky-9.png) |
| AlmaLinux 9 | Docker Official Image rootfs | PASS | [Raw log](evidence/alma-9.txt) · [Screenshot](evidence/alma-9.png) |
| CentOS Stream 9 | CentOS Quay rootfs | PASS | [Raw log](evidence/centos-stream-9.txt) · [Screenshot](evidence/centos-stream-9.png) |
| Fedora 44 | Docker Official Image rootfs | PASS | [Raw log](evidence/fedora-44.txt) · [Screenshot](evidence/fedora-44.png) |
| Red Hat UBI 9 | Red Hat UBI rootfs; not a booted RHEL VM | PASS | [Raw log](evidence/ubi-9-docker.txt) · [Screenshot](evidence/ubi-9-docker.png) |
| Amazon Linux 2023 | Official image plus GNU tools from signed Amazon RPMs | PASS | [Raw log](evidence/amazon-2023.txt) · [Screenshot](evidence/amazon-2023.png) |


## What's verified

- Full + two ordered incrementals; restored paths and SHA-256 hashes match
  the reference fixture, including a changed file, new file and deletion.
- A missing ancestor and a corrupt archive fail closed. Neither failure
  publishes a partial restore. Existing targets and symlinks are refused.
- Concurrent backup is refused when the store is locked. An unreadable file
  and an accidental source change do not advance the committed HEAD.
- A subsequent full backup starts a new active chain. Each image's exact
  release and GNU tar version, plus image digest where applicable, are in
  the raw log. PNGs are screenshots of **rendered transcripts**, not staged
  desktop evidence; the text logs preserve the actual output.

## Reproduce at zero cost

```bash
bash tests/backup-chain-smoke.sh
bash 20-CI/check-evidence-refs.sh
```

[The Actions workflow](../.github/workflows/backup-regression.yml) is included
for the public repo's standard runners. Its YAML was checked locally; the
workflow itself has **not** been run on GitHub. CI resolves an image digest,
logs it, and runs the regression without network access or privileged mode
inside the test container. It needs neither repository secrets nor billing
changes. See [GitHub Actions billing](https://docs.github.com/en/actions/concepts/billing-and-usage).

## What isn't covered

No catch-all promise of support for every distro, variant, CPU or
filesystem. The new test does not verify systemd, SELinux, LVM, boot, HA,
database state, or networking. Those require separately scoped VM tests;
see the repo's historical [RHEL VM evidence](../RHEL-Test/) and [previous
distro matrix](../Distro-Test/) for earlier results, not fresh passes.

Development runs also exposed that several minimal images do not ship
`cmp`; the final tests no longer require it. Amazon Linux's bare image
lacked GNU tar, gzip, Findutils and flock; the final Amazon log records the
signed packages used. The interim failed transcripts are retained as
`*-base.txt` in [evidence](evidence/). The [repository checks](evidence/repository-checks.txt)
are separate from runtime verification.
