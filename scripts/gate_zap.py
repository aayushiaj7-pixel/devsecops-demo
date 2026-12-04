"""Quality gate for ZAP results: block on High-risk alerts (Table 6.1, stage 7)."""
import json
import os
import sys
from collections import Counter

RISK = {"3": "High", "2": "Medium", "1": "Low", "0": "Informational"}
data = json.load(open(sys.argv[1]))
label = sys.argv[2] if len(sys.argv) > 2 else "ZAP"
alerts = [a for site in data.get("site", []) for a in site.get("alerts", [])]
counts = Counter(RISK.get(str(a.get("riskcode")), "?") for a in alerts)
report_only = os.environ.get("REPORT_ONLY") == "true"

lines = [f"### DAST ({label})", "", "| Risk | Alert | Instances |", "|---|---|---|"]
for a in sorted(alerts, key=lambda a: -int(a.get("riskcode", 0))):
    lines.append(f"| {RISK.get(str(a.get('riskcode')), '?')} | {a.get('alert')} | {a.get('count', len(a.get('instances', [])))} |")
lines.append("")
lines.append("Totals: " + ", ".join(f"{k}: {v}" for k, v in counts.items()))
summary = "\n".join(lines) + "\n"
print(summary)
with open(os.environ.get("GITHUB_STEP_SUMMARY", os.devnull), "a") as fh:
    fh.write(summary)

if counts.get("High") and not report_only:
    print("GATE FAILED: High-risk DAST alert(s) present.")
    sys.exit(1)
print("GATE PASSED" + (" (report-only mode)" if report_only else ""))
