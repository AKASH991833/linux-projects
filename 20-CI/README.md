# 20 — CI: GitHub Actions

Roadmap item 8 of the advanced series. Real pipeline, tested locally first:
the exact commands in the workflow were run by hand and their output is in
`local-ci-run.txt`.

## Activate (one minute, free)

GitHub only runs workflows from `.github/workflows/`, and the repo push
token has no `workflow` scope, so the pipeline ships as `ci.yml` here.
To activate: GitHub web UI -> Add file -> Create new file -> name it
`.github/workflows/ci.yml` -> paste this file -> Commit. From then on it
runs on every push/PR.

## What the pipeline does (once active, on every push/PR)

1. **ShellCheck** (warning+) over all 12 shell scripts in the repo.
2. **Ansible syntax check** on both playbooks (07 baseline, 13 roles),
   after installing ansible-core + collections from requirements.yml.
3. **Evidence integrity**: every `RHEL-Test/raw/...` file referenced in any
   README/CHANGELOG must exist on disk (check-evidence-refs.sh).

## What the FIRST local run caught (fixed in this commit)

- `user-onboard.sh`: SKEL_DIR set but never used -> now passed to useradd -k.
- `run-all-tests.sh`: `eval "$@"` replaced by a safe `"$@"` invocation, and
  the `$?`-after-echo bug (it reported echo's exit code, not the command's)
  fixed with an explicit rc capture.
- Ansible: syntax check failed without the ansible.posix collection ->
  requirements.yml added to both playbooks, CI installs it.

That's the point of CI: these shipped green only after the pipeline existed.
