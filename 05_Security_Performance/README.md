# 05 – Security and Performance Testing (Project Week 5)

| Brief deliverable | File |
|---|---|
| **Screenshot evidence, one per test** | `week 5 evidence/` – 13 security test cards + Werkzeug debugger screenshot (TC-SEC-013) |
| Threat / STRIDE table | `STRIDE_Threat_Model.md` |
| Security test cases and findings | `test_security.py` (13 automated) + TC-SEC-013 (manual) · `PyTodo QA Data Collection (Week 5).xlsx` |
| Performance objective and workload | `Performance_Test_Report.md` §1–2 · `performance/locustfile.py` |
| Performance results and interpretation | `Performance_Test_Report.md` §3–4 · `performance/results/` |
| Limitations and recommendations | `Performance_Test_Report.md` §5, `STRIDE_Threat_Model.md` §4 |

**Results:** Security 6/14 pass · Performance 3/5 pass.

**Safety:** all security tests run only on our local copy, with a temporary database, through the Flask test client. We did no uncontrolled penetration testing and scanned no third-party systems, as the brief requires.

```bash
pytest 05_Security_Performance -v
cd app && python app.py   # then, in another terminal:
bash 05_Security_Performance/performance/run_performance.sh
```
