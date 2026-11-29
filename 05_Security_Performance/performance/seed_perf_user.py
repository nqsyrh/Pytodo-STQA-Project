"""Create perf_user with 100 tasks on the running app (BASE_URL)."""
import os
import sys

import requests

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))
import qa_config as C  # noqa: E402

s = requests.Session()
s.post(C.BASE_URL + C.API["register"], json={"username": "perf_user", "password": C.PASSWORD})
assert s.post(C.BASE_URL + C.API["login"], json={"username": "perf_user", "password": C.PASSWORD}).ok
for i in range(100):
    s.post(C.BASE_URL + C.API["tasks"], json={C.K_TITLE: f"seed task {i}", C.K_CAT_ID: i % 4 + 1})
print("perf_user ready with 100 tasks")
