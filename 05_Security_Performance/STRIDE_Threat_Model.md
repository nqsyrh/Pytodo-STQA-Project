# STRIDE Threat Model and Security Tests

We followed the course's threat-modelling steps: (1) decompose the app into assets and data flows; (2) apply STRIDE to each; (3) decide mitigations; (4) derive safe test cases.

## 1. Assets and data flows

Browser ⇄ Flask (session cookie signed with `SECRET_KEY`) ⇄ SQLite (`users`, `tasks`, `categories`). Entry points: HTML forms, JSON API, query strings (`q`, `page`, `category`, `status`), the session cookie, and error pages.

## 2. STRIDE table

| Asset / function | STRIDE | Threat | Property | Test(s) | Result |
|---|---|---|---|---|---|
| Login / session cookie | Spoofing | Attacker forges a session cookie with the secret in the source code | Authenticity | TC-SEC-002, TC-SEC-003 | Forgery works (DEF-014) |
| Login | Spoofing | Password guessing with unlimited attempts | Authenticity | TC-SEC-004 | No limit (DEF-019) |
| Logout | Spoofing | Stolen cookie replayed after logout | Authenticity | TC-SEC-005 | Still valid (DEF-020) |
| Task API (PUT/DELETE) | Tampering | User changes or deletes another user's task | Integrity | TC-SEC-007, TC-SEC-008 | PUT safe; DELETE unsafe (DEF-005) |
| Web forms | Tampering | Cross-site request forges delete/toggle | Integrity | TC-SEC-006 | Accepted (DEF-015) |
| Task list page | Tampering | Stored script in a title runs in the viewer's browser (XSS) | Integrity | TC-SEC-012 | Rendered (DEF-007) |
| All actions | Repudiation | User denies deleting or changing a task; no audit trail | Non-repudiation | Code review (no logging in app.py) | No audit log (observation) |
| Task search | Information disclosure | SQL injection returns other users' tasks | Confidentiality | TC-SEC-010 | Leaks data (DEF-006) |
| Task API (GET) | Information disclosure | Reading another user's task by id | Confidentiality | TC-SEC-009, TC-API-024 | Protected (404) |
| Error pages | Information disclosure | Debugger shows code and paths | Confidentiality | TC-SEC-013 (manual) | Exposed (DEF-014) |
| User table | Information disclosure | Passwords readable if DB copied | Confidentiality | TC-SEC-011 | Hashed (scrypt) |
| Task list / dashboard | Denial of service | One invalid date crashes the user's pages | Availability | TC-API-017, TC-BB-049 | Crashes (DEF-008) |
| Login | Denial of service | Burst of logins slows the server | Availability | TC-PERF-003/004 | Slow > 1 s (DEF-026) |
| Edit page / API | Elevation of privilege | Normal user acts on another user's resources | Authorization | TC-SEC-014, TC-SEC-008 | Edit page safe; API delete unsafe (DEF-005) |

## 3. Findings (14 tests: 6 pass, 8 fail)

Passed: passwords are stored as salted scrypt hashes; cookies are HttpOnly; cookies signed with the wrong key are rejected; GET, PUT and the edit page refuse other users' tasks.

The three most serious findings are fully reproducible:
1. **Session forgery (DEF-014).** Using only the `SECRET_KEY` written in `app.py`, we signed a cookie for user 2 and read that user's private task (TC-SEC-003).
2. **SQL injection with data leak (DEF-006).** The search text `x%' OR user_id != 0 OR title LIKE '%` made the API return another user's task (TC-SEC-010).
3. **Debugger exposed (DEF-014).** With `debug=True`, any server error shows the Werkzeug Debugger with the traceback and file paths (TC-SEC-013, manual).

Other failures: cross-user delete (DEF-005), stored XSS (DEF-007), no CSRF protection (DEF-015), no login-attempt limit (DEF-019), cookie valid after logout (DEF-020).

![Werkzeug debugger exposed](week%205%20evidence/werkzeug_debugger_TC-SEC-013.png)

### TC-SEC-013 manual procedure
1. `cd app && python app.py` (debug on, as supplied).
2. Log in. Send `POST /api/tasks {"title":"x","due_date":"2026-13-45"}`.
3. Open `/` in the browser and screenshot the Werkzeug Debugger page into `week 5 evidence/werkzeug_debugger.png`.
4. Do **not** use the debugger console.

## 4. Recommendations
Scope every query by `user_id` (DEF-005). Use parameterised SQL everywhere (DEF-006). Remove `|safe` and keep Jinja autoescape (DEF-007). Move `SECRET_KEY` to an environment variable and turn debug off (DEF-014). Add CSRF tokens with Flask-WTF (DEF-015). Rate-limit login (DEF-019). Use server-side sessions or a session version that logout invalidates (DEF-020). Add an audit log for create, edit and delete actions (repudiation). Add Bandit to CI.

**Limitations:** we did no automated scanner (e.g. OWASP ZAP), because the brief does not allow uncontrolled testing. We did not test infrastructure or TLS, since the app only runs locally.
