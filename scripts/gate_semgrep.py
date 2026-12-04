"""Quality gate for Semgrep results (Table 6.2: block High/Critical, warn on the rest)."""
import json
import os
import sys
from collections import Counter

BLOCKING = {"ERROR", "HIGH", "CRITICAL"}

report = json.load(open(sys.argv[1]))
results = report.get("results", [])
counts = Counter(r["extra"]["severity"] for r in results)
blocking = [r for r in results if r["extra"]["severity"] in BLOCKING]
report_only = os.environ.get("REPORT_ONLY") == "true"

lines = ["### SAST (Semgrep)", "", "| Severity | Count |", "|---|---|"]
lines += [f"| {sev} | {n} |" for sev, n in sorted(counts.items())] or ["| none | 0 |"]
lines += ["", "| Severity | Rule | File:Line |", "|---|---|---|"]
for r in results:
    lines.append(f"| {r['extra']['severity']} | {r['check_id'].split('.')[-1]} | {r['path']}:{r['start']['line']} |")
summary = "\n".join(lines) + "\n"
print(summary)
with open(os.environ.get("GITHUB_STEP_SUMMARY", os.devnull), "a") as fh:
    fh.write(summary)

if blocking and not report_only:
    print(f"GATE FAILED: {len(blocking)} blocking SAST finding(s).")
    sys.exit(1)
print("GATE PASSED" + (" (report-only mode)" if report_only and blocking else ""))
