# For the portable regression only. No systemd or privileged container needed.
ARG BASE_IMAGE
FROM ${BASE_IMAGE}
RUN set -eux; \
    if command -v tar && command -v flock && command -v gzip && command -v find; then exit 0; fi; \
    if command -v apt-get >/dev/null; then \
      apt-get update; apt-get install -y --no-install-recommends bash coreutils diffutils findutils grep gzip tar util-linux; \
      rm -rf /var/lib/apt/lists/*; \
    elif command -v dnf >/dev/null; then \
      dnf install -y bash findutils grep gzip tar util-linux-core; dnf clean all; \
    elif command -v microdnf >/dev/null; then \
      microdnf install -y bash diffutils findutils grep gzip tar util-linux; microdnf clean all; \
    else echo 'No supported package manager for this test image' >&2; exit 1; fi
USER 1000:1000
WORKDIR /lab
ENTRYPOINT ["bash", "tests/backup-chain-smoke.sh"]
