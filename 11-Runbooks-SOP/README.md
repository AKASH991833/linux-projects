# 11 - Runbooks and SOPs

Checklists written so any new admin can do the task at 3 AM without calling
anyone. Each one links the deep-dive folder.

| Runbook | Use when |
|---|---|
| [new-employee.md](new-employee.md) | someone joins (account, groups, keys, sudo) |
| [fstab-change.md](fstab-change.md) | any edit to /etc/fstab |
| [disk-full.md](disk-full.md) | disk alert fires |
| [website-down.md](website-down.md) | site unreachable |
| [restore-drill.md](restore-drill.md) | monthly DR test day |
| [employee-leaves.md](employee-leaves.md) | offboarding an account safely |

Rules for runbooks here: every command is copy-pasteable, every destructive
step says what it destroys, and every runbook ends with "how you know it
worked".
