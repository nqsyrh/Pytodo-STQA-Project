"""Combine Locust CSVs into results/summary.csv and the p95 chart."""
import csv
import glob
import os

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
rows = []
for path in sorted(glob.glob(os.path.join(HERE, "results", "u*_stats.csv")),
                   key=lambda p: int(os.path.basename(p)[1:].split("_")[0])):
    users = int(os.path.basename(path)[1:].split("_")[0])
    for r in csv.DictReader(open(path)):
        if r["Name"] == "Aggregated":
            continue
        rows.append({"users": users, "request": r["Name"], "avg_ms": round(float(r["Average Response Time"]), 1),
                     "p95_ms": r["95%"], "req_s": round(float(r["Requests/s"]), 2), "failures": r["Failure Count"]})
with open(os.path.join(HERE, "results", "summary.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(rows[0]))
    w.writeheader()
    w.writerows(rows)
plt.figure(figsize=(7, 4))
for name in sorted({r["request"] for r in rows}):
    pts = [(r["users"], float(r["p95_ms"])) for r in rows if r["request"] == name]
    plt.plot(*zip(*pts), marker="o", label=name)
plt.axhline(1000, ls="--", c="grey", label="1,000 ms criterion")
plt.yscale("log"); plt.xlabel("Virtual users"); plt.ylabel("p95 (ms, log)"); plt.legend(); plt.tight_layout()
plt.savefig(os.path.join(HERE, "results", "p95_by_users.png"), dpi=150)
print("summary.csv and p95_by_users.png written")
