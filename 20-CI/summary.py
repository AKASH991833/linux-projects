"""Summarize known labels only. Keep host data and raw logs off GitHub."""
from pathlib import Path
import re
import sys

checks = ("sys-health", "disk-image", "security-audit", "user-onboard",
          "user-offboard", "backup-full", "backup-inc", "restore-drill", "log-watch")
print("## Disposable Ubuntu checks\n\n| Check | Exit | Detail |\n|---|---|---|")
for num, name in enumerate(checks, 1):
    path = Path(sys.argv[1]) / f"{num:02}-{name}.txt"
    data = path.read_text(errors="replace") if path.is_file() else ""
    status = re.search(r"# exit code: (\d+)\s*\Z", data)
    code = status[1] if status else "missing"
    detail = []
    if num == 1:
        for label, marker in [("CPU load", "!! 1-min load"), ("Memory", "% memory available"),
                              ("Disk warning", "!! WARNING:"), ("Disk critical", "!! CRITICAL:"),
                              ("Failed units", "failed service(s)")]:
            if marker in data:
                detail.append(label)
    if num == 3:
        result = re.search(r"\(pass (\d+), warn (\d+), fail (\d+)\)", data)
        if result:
            detail.append("Pass {}, warnings {}, failures {}".format(*result.groups()))
    print(f"| {name} | {code} | {', '.join(detail)} |")
    if detail:
        print(name, *detail, file=sys.stderr)
