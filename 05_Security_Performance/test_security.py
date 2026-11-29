"""
Week 5 - Security tests derived from the STRIDE table (13 automated + TC-SEC-013 manual).

SAFE AND CONTROLLED: every test runs against the local copy through the Flask
test client with a throw-away temporary database. No network, no third-party
systems, no uncontrolled penetration testing (brief, Week 5).
"""
import os
import re
import sqlite3

import pytest
from flask import Flask
from flask.sessions import SecureCookieSessionInterface

import qa_config as C
import qa_support as S

pytestmark = pytest.mark.security
REG = pytest.mark.regression


def signed_cookie(secret, payload):
    """Sign a Flask session cookie with a given secret (what an attacker could do)."""
    fake = Flask("attacker")
    fake.secret_key = secret
    return SecureCookieSessionInterface().get_signing_serializer(fake).dumps(payload)


def secret_from_source():
    """Read a hard-coded secret key from app.py, if there is one."""
    src = open(os.path.join(C.APP_DIR, C.APP_MODULE + ".py"), encoding="utf-8").read()
    m = re.search(r"""(?:SECRET_KEY['"]?\]?\s*=|secret_key\s*=)\s*['"]([^'"]+)['"]""", src)
    return m.group(1) if m else None


def user_id(c):
    """id of the logged-in user, taken from a task they own."""
    tid = S.create_task_id(c, "id probe")
    t = c.get(S.api("task", id=tid)).get_json()
    c.delete(S.api("task", id=tid))
    return t.get("user_id")


def test_tc_sec_001(client):
    S.api_register(client, C.USER1)
    r = S.api_login(client, C.USER1)
    cookie = r.headers.get("Set-Cookie", "")
    assert "HttpOnly" in cookie


def test_tc_sec_002(app, user2):
    """A cookie signed with the wrong key is rejected."""
    attacker = app.test_client()
    attacker.set_cookie(C.SESSION_COOKIE, signed_cookie("wrong-key", {C.SESSION_USER_KEY: 2}))
    assert S.api_tasks(attacker).status_code == 401


@REG
@pytest.mark.defect("DEF-014")
def test_tc_sec_003(app, user1, user2):
    """Spoofing: knowing the source code must not let anyone forge a session."""
    S.create_task_id(user2, "qa_user2 secret plan")
    secret = secret_from_source()
    if secret is None:
        pytest.skip("no hard-coded secret in app.py - threat mitigated")
    victim = user_id(user2) or 2
    attacker = app.test_client()
    attacker.set_cookie(C.SESSION_COOKIE, signed_cookie(secret, {C.SESSION_USER_KEY: victim}))
    r = S.api_tasks(attacker)
    leaked = r.status_code == 200 and "qa_user2 secret plan" in r.get_data(as_text=True)
    assert not leaked, "DEF-014: cookie forged with SECRET_KEY from app.py read qa_user2's tasks"


@pytest.mark.defect("DEF-019")
def test_tc_sec_004(client):
    S.api_register(client, C.USER1)
    codes = [S.api_login(client, C.USER1, f"Wrong{n:02d}xx").status_code for n in range(20)]
    assert 429 in codes or S.api_login(client, C.USER1).status_code != 200, \
        "DEF-019: 20 failed logins, no lockout or rate limit"


@pytest.mark.defect("DEF-020")
def test_tc_sec_005(app):
    c = app.test_client()
    S.signup(c, C.USER1)
    stolen = c.get_cookie(C.SESSION_COOKIE).value
    S.web_logout(c)
    thief = app.test_client()
    thief.set_cookie(C.SESSION_COOKIE, stolen)
    assert S.api_tasks(thief).status_code == 401, "DEF-020: cookie still valid after logout"


@REG
@pytest.mark.defect("DEF-015")
def test_tc_sec_006(user1):
    """CSRF: a cross-site form post without a token must be refused."""
    tid = S.create_task_id(user1, "csrf target")
    user1.post(S.route("delete_task", id=tid),
               headers={"Origin": "http://evil.example", "Referer": "http://evil.example/x"})
    assert user1.get(S.api("task", id=tid)).status_code == 200, "DEF-015: task deleted by forged request"


def test_tc_sec_007(user1, user2):
    other = S.create_task_id(user2, "untouchable")
    r = user1.put(S.api("task", id=other), json={C.K_TITLE: "tampered"})
    assert r.status_code in (403, 404)
    assert user2.get(S.api("task", id=other)).get_json()[C.K_TITLE] == "untouchable"


@REG
@pytest.mark.defect("DEF-005")
def test_tc_sec_008(user1, user2):
    other = S.create_task_id(user2, "do not delete")
    user1.delete(S.api("task", id=other))
    assert user2.get(S.api("task", id=other)).status_code == 200, "DEF-005: cross-user delete succeeded"


@REG
def test_tc_sec_009(user1, user2):
    other = S.create_task_id(user2, "private")
    assert user1.get(S.api("task", id=other)).status_code == 404


@REG
@pytest.mark.defect("DEF-006")
def test_tc_sec_010(user1, user2):
    S.create_task_id(user2, "qa_user2 diary")
    S.create_task_id(user1, "mine")
    payload = "x%' OR user_id != 0 OR title LIKE '%"
    r = S.api_tasks(user1, **{C.Q_SEARCH: payload})
    assert "qa_user2 diary" not in r.get_data(as_text=True), "DEF-006: SQL injection leaked another user's task"


def test_tc_sec_011(app_db, user1):
    _, _, db_path = app_db
    con = sqlite3.connect(db_path)
    rows = [r for r in con.execute("SELECT * FROM users")]
    con.close()
    values = [str(v) for row in rows for v in row]
    assert C.PASSWORD not in values, "plain-text password stored"
    assert any(v.startswith(("scrypt:", "pbkdf2:", "$2b$", "argon2")) for v in values)


@REG
@pytest.mark.defect("DEF-007")
def test_tc_sec_012(user1):
    S.create_task_id(user1, "<script>alert(1)</script>")
    html = S.text(S.page(user1))
    assert "<script>alert(1)</script>" not in html, "DEF-007: stored XSS - script rendered unescaped"


# TC-SEC-013 (debugger exposed) is MANUAL: see Security_Test_Cases.xlsx and evidence/.


def test_tc_sec_014(user1, user2):
    other = S.create_task_id(user2, "edit target")
    r = user1.get(S.route("edit_task", id=other))
    assert r.status_code in (302, 303, 403, 404)
    assert "edit target" not in r.get_data(as_text=True)
