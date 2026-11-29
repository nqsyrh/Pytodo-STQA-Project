# Live Demonstration Script

**Target time:** about 5 minutes (slide 16).
**Driver:** Shervona Faith Julian (laptop). **Speakers:** Nureen, Afiqah, Shervona, Syafiqah, as listed per step.
**Runner:** `09_Presentation/demo.ps1` prints each command before running it and waits for Enter between steps.

## 1. Preparation (the day before)

The app in `app/` is the supplied copy and has not been modified. Every automated test creates its own temporary SQLite database and disposable accounts (`qa_user1`, `qa_user2`). The runner deletes only `app/pytodo_pro.db`, the local database used for the browser part.

Run these in **PowerShell** from the repository root:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r app\requirements.txt -r requirements-test.txt
powershell -ExecutionPolicy Bypass -File 09_Presentation\demo.ps1 -Check    # must end with READY
```

Then do one full rehearsal and **screen-record it** (Windows 11: Snipping Tool, Win + Shift + R) as `demo_backup.mp4`.

Checklist for presentation day: laptop charged and on power · venv active · Chrome installed · terminal font enlarged (Ctrl + =) · `demo_backup.mp4` on the desktop · notifications off.

## 2. The demo: one requirement, end to end

**Requirement:** a user may only see and delete their own tasks.

```powershell
powershell -ExecutionPolicy Bypass -File 09_Presentation\demo.ps1
```

| Step | Who | What happens | Expected | Say |
|---|---|---|---|---|
| 1 | Afiqah | Browser: register `demo_user` / `abcdefgh`, then `abcdefghi`; add a task due today | "Password must be at least 8 characters"; then the task shows **Overdue** | "Exactly 8 is rejected (DEF-002). Due today shows Overdue (DEF-001). Both sit on a boundary." |
| 2 | Shervona | `python -m pytest -m unit -q --tb=no -rf` | **26 passed, 3 failed** | "All 5 basis paths are covered, yet 3 tests fail: coverage is not correctness." |
| 3 | Shervona | `python -m pytest -k "tc_api_043 or tc_api_024 or tc_api_042" -v --tb=short` | **2 passed, 1 failed** | "Logged out: 401. Reading another user's task: 404. But deleting it: 200, and the task is gone." |
| 4 | Syafiqah | Opens DEF-005 in `07_Test_Management/Defect_Reports.md` | Critical / High | "GET checks the owner, DELETE doesn't. After a fix, TC-API-042 becomes the regression check." |
| 5 | Shervona | `$env:HEADLESS="0"; python -m pytest -m ui -k "at_004" -v` | Chrome drives itself; **AT-004 fails** | "The same DEF-001, end to end, with the Page Object Model." |
| 6 | Nureen | Opens `PyTodo_Test_Management.xlsx` (RTM, Defect Log), then `.github/workflows/qa.yml` | Traceability; pipeline stages | "Every requirement traces to tests, every failure to a defect, and CI re-runs them on every change." |

If one step fails, re-run from the next step: `demo.ps1 -From 4`.

Show security results from test output only; never type attack payloads live in the browser.

## 3. Verified results

Checked on 29 November 2026 on a fresh copy of this repository: setup check 10 passed; unit 26 passed / 3 failed; core API demo 2 passed / 1 failed (TC-API-042, DEF-005); AT-004 fails with "badge shows ... Overdue" (DEF-001). A run on a different machine may differ slightly. If it does, say so; never present an old result as a new live run.

## 4. Fallback

If the environment fails, **do not debug on stage.** Instead:
1. Play `demo_backup.mp4` from the same step.
2. Or show the saved logs: `09_Presentation/evidence/demo_check_log.txt`, then `07_Test_Management/Execution_Evidence/pytest_all.log` and `run_full_suite_summary.png`.

Introduce them as "our saved run from 27 November 2026", not as a live result.

## 5. Questions to rehearse

- **Why does 100% helper coverage still have failures?** Coverage shows which code ran. Assertions check whether the result was right. The boundary rules themselves are wrong.
- **Why does GET pass while DELETE fails?** The GET route and the web delete form check `user_id`, but the API DELETE route (app.py line 459) does not. Each endpoint must enforce it independently.
- **Why not release with a 71.6% pass rate?** One reproduced vulnerability that deletes other users' data outweighs any pass percentage.
- **Why 183 test cases but only 137 tests in the verified pytest run?** 183 = 137 pytest tests + 10 Selenium tests (run separately in Chrome, Edge and Firefox) + 36 manual checks (GUI, usability, accessibility, compatibility). Each group's evidence is in its week folder, and none is counted twice.
- **Do you claim ISO compliance or a CMMI level?** No. We used the standards as frameworks. No certification or appraisal took place.
- **Did you fix the app?** No. The assignment evaluates the supplied source, so it is unmodified. We recommend fixes only.
