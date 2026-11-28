# Containers with Rootless Podman on RHEL 9.8

A full container cycle run live on the RHEL 9.8 practice VM: pull, build, run,
publish a port, curl the proof, exec inside, inspect, SELinux context, cleanup.
Evidence: [RHEL-Test/raw/57-containers.txt](../RHEL-Test/raw/57-containers.txt).

## How it works

Podman ships with RHEL 9 (v5.8.2 here) and needs **no daemon and no root**.
Everything in this capture runs as the unprivileged ec2-user - rootless
containers, the way Red Hat recommends.

- **Pull**: `podman pull registry.access.redhat.com/ubi9/ubi-minimal:9.5` -
  Red Hat's free UBI base image, no registry login, no rate-limit games.
- **Build**: the included [Containerfile](Containerfile) adds python3 on
  ubi-minimal and bakes a tiny web page -> `practice-web:1.0` (168MB).
- **Run**: `podman run -d --name web1 -p 8090:8000 practice-web:1.0` publishes
  the container's 8000 on the host's 8090. `curl http://127.0.0.1:8090/`
  returns our page - the whole path works.
- **Isolation**: the container counts 5 PIDs in /proc vs 162 on the host -
  its own PID namespace.
- **SELinux**: the container process runs confined as `container_t` with
  SELinux in Enforcing mode. No permissive, no disabled security.
- **Cleanup**: stop, rm, rmi - disk back to where it started.

## Two real gotchas this run hit (kept in the raw)

1. **Port 8080 was already taken** by the HAProxy frontend from
   `17-High-Availability` - "Failed to bind port 8080". Moved to 8090.
   Real infrastructure shares boxes; check your ports.
2. **A failed `podman run` still claims the container name.** The first
   attempt created a stopped `web1` before failing, so the retry hit
   "container name is already in use". `podman rm` before re-running.

Rootless notes: `loginctl enable-linger ec2-user` gives podman a proper user
session (kills the cgroup-manager warnings), and rootless networking is
pasta userspace networking - no bridge IP, ports publish through the host.
