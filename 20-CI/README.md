# Continuous integration

[Workflow](../.github/workflows/ci.yml) · [Run history](https://github.com/AKASH991833/linux-projects/actions/workflows/ci.yml)

- Lint scripts, check playbook syntax and validate evidence references.
- Run `bash lab.sh test` in temporary directories. Corrupt data must fail verification.
- Render both HA configurations. Stop and restart HAProxy on an isolated node.
  Require a single VIP owner and an HTTP response from an independent client.
- Test Terraform with local files and a mock AWS provider.
- Pull requests exercise [the deployment profiles](../LAB.md) on ephemeral Rocky VMs.

The older local-ci-run.txt is an archive of the first local run.

## What the FIRST local run caught (fixed in this commit)

- `user-onboard.sh`: SKEL_DIR set but never used -> now passed to useradd -k.
- `run-all-tests.sh`: `eval "$@"` replaced by a safe `"$@"` invocation, and
  the `$?`-after-echo bug (it reported echo's exit code, not the command's)
  fixed with an explicit rc capture.
- Ansible: syntax check failed without the ansible.posix collection ->
  requirements.yml added to both playbooks, CI installs it.

That's the point of CI: these shipped green only after the pipeline existed.
