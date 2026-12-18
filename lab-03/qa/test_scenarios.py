"""Scenarios of our own, beside the five in test_smoke.py.

Black box: everything goes over HTTP to whatever QA_BASE_URL points at, so the
same file runs against the QA stack here and against an environment later.
"""
import os
from concurrent.futures import ThreadPoolExecutor

import requests

BASE = os.environ.get("QA_BASE_URL", "http://localhost:8080")
PARTNER = os.environ.get("QA_PROFILE", "") == "partner"


def test_counter_lives_in_postgres():
    # the stack gives the app a database; a counter in the container's own
    # filesystem would be lost with the container (see REGRESSION.md)
    assert requests.get(f"{BASE}/ready", timeout=5).json()["store"] == "postgres"
    assert requests.get(f"{BASE}/visits", timeout=5).json()["store"] == "postgres"


def test_parallel_visits_are_all_counted():
    before = requests.get(f"{BASE}/visits", timeout=5).json()["visits"]
    with ThreadPoolExecutor(max_workers=10) as pool:
        codes = list(pool.map(lambda _: requests.get(f"{BASE}/visits", timeout=10).status_code, range(10)))
    assert codes == [200] * 10
    after = requests.get(f"{BASE}/visits", timeout=5).json()["visits"]
    # ten in parallel and this one: nothing lost on the way to the database
    assert after == before + 11


def test_post_to_health_is_405():
    # the routes are GET only; a method the app does not serve is refused, not ignored
    assert requests.post(f"{BASE}/health", timeout=5).status_code == 405


def test_price_names_the_sku_and_where_it_asked():
    r = requests.get(f"{BASE}/price/MK-II", timeout=10)
    body = r.json()
    assert body["sku"] == "MK-II"
    assert body["source"].endswith("/v1/catalog/MK-II")
    if PARTNER:
        assert r.status_code == 200
        assert body["currency"] == "UAH"
    else:
        # no partner in this stack: the app says so instead of hanging or lying
        assert r.status_code == 502
        assert body["error"]
