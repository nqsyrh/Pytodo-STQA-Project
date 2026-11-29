# Performance Test Report (TC-PERF-001..005)

## 1. Objective (defined before execution)
Measure response time (average and 95th percentile), throughput (requests/s) and error rate as the number of users increases, and find the first request type to break the criterion.
**Pass criterion:** p95 < 1,000 ms and 0% errors for every request type.

## 2. Workload and environment
| Item | Value |
|---|---|
| Tool | Locust (`performance/locustfile.py`) |
| User behaviour | Log in once as `perf_user` (100 tasks), then with 1–2 s think time: 60% GET /api/tasks, 30% GET /api/dashboard, 10% POST /api/tasks |
| Load levels | 1, 10, 25, 50 users (all start at once), 40 s each |
| Stress step | 100 users added at 10 per second, 40 s |
| Server | Flask development server, debug on, SQLite |
| Machine | Load generator and server on the same 2-vCPU / 8 GB machine |

## 3. Results
| Users | Task list avg / p95 (ms) | Dashboard avg / p95 (ms) | Login avg / p95 (ms) | Req/s | Errors | Result |
|---|---|---|---|---|---|---|
| 1 | 4.4 / 5 | 5.0 / 6 | 117.3 / 120 | 0.72 | 0 | Pass |
| 10 | 4.2 / 6 | 6.0 / 11 | 567.3 / 610 | 6.87 | 0 | Pass |
| 25 | 5.4 / 9 | 6.9 / 10 | 1105.9 / **1200** | 17.06 | 0 | **Fail** |
| 50 | 7.0 / 9 | 10.1 / 12 | 2105.8 / **2500** | 33.15 | 0 | **Fail** |
| 100 (stress) | 5.9 / 16 | 12.2 / 45 | 482.9 / 560 | 61.36 | 0 | Pass |

![p95](performance/results/p95_by_users.png)

## 4. Interpretation
- Task list and dashboard stayed fast at every level (p95 ≤ 45 ms). Throughput grew roughly linearly with users, and there were no errors.
- **Login is the bottleneck (DEF-026).** When all users log in in the same second, CPU-heavy scrypt password hashing makes requests queue. Login p95 reached 1,200 ms at 25 users and 2,500 ms at 50.
- With a gradual ramp (stress step), 100 users logged in at about 483 ms. This shows that the problem is bursts, not the number of users.

## 5. Limitations and recommendations
The development server, a CPU shared with the load generator, SQLite, short runs and no CPU or memory monitoring mean these results show **trends, not production capacity**. Recommendations: run on a production WSGI server (gunicorn/waitress) with debug off; add login rate limiting; repeat the test on production-like hardware, with monitoring, for at least 10 minutes per level.
