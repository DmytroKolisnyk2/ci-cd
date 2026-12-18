import pytest
import requests

import app as catshop


@pytest.fixture
def client(tmp_path, monkeypatch):
    # every test gets its own counter file and no database
    monkeypatch.setattr(catshop, "COUNTER_FILE", tmp_path / "visits.txt")
    monkeypatch.setattr(catshop, "DATABASE_URL", None)
    catshop.app.config["TESTING"] = True
    return catshop.app.test_client()


def test_health_answers_ok(client):
    r = client.get("/health")
    assert r.status_code == 200
    assert r.get_data(as_text=True) == "ok\n"


def test_ready_with_a_writable_file_store(client):
    r = client.get("/ready")
    assert r.status_code == 200
    assert r.get_json()["ready"] is True
    assert r.get_json()["store"].startswith("file:")


def test_visits_count_up_and_land_in_the_file(client):
    assert client.get("/visits").get_json() == {"visits": 1, "store": "file"}
    assert client.get("/visits").get_json() == {"visits": 2, "store": "file"}
    assert catshop.COUNTER_FILE.read_text() == "2"


def test_visits_503_when_the_store_cannot_be_written(client, tmp_path, monkeypatch):
    blocker = tmp_path / "not-a-dir"
    blocker.write_text("")
    monkeypatch.setattr(catshop, "COUNTER_FILE", blocker / "visits.txt")
    r = client.get("/visits")
    assert r.status_code == 503
    assert "error" in r.get_json()


def test_ready_503_when_the_database_is_unreachable(client, monkeypatch):
    # port 1 on loopback refuses at once, so this fails fast instead of timing out
    monkeypatch.setattr(catshop, "DATABASE_URL", "postgresql://u:p@127.0.0.1:1/db")
    r = client.get("/ready")
    assert r.status_code == 503
    assert r.get_json()["ready"] is False


class FakeResponse:
    def __init__(self, status, body):
        self.status_code = status
        self._body = body

    def raise_for_status(self):
        if self.status_code >= 400:
            raise requests.HTTPError(f"{self.status_code} from partner")

    def json(self):
        return self._body


def test_price_comes_from_the_partner(client, monkeypatch):
    calls = []

    def fake_get(url, timeout):
        calls.append((url, timeout))
        return FakeResponse(200, {"sku": "MK-II", "price": "1234.56", "currency": "UAH"})

    monkeypatch.setattr(catshop.requests, "get", fake_get)
    r = client.get("/price/MK-II")
    assert r.status_code == 200
    assert r.get_json()["price"] == "1234.56"
    assert calls == [(f"{catshop.PARTNER_URL}/v1/catalog/MK-II", catshop.PARTNER_TIMEOUT)]


@pytest.mark.parametrize("failure", [
    FakeResponse(500, {}),
    requests.Timeout("read timed out"),
])
def test_partner_failure_surfaces_as_502(client, monkeypatch, failure):
    def fake_get(url, timeout):
        if isinstance(failure, Exception):
            raise failure
        return failure

    monkeypatch.setattr(catshop.requests, "get", fake_get)
    r = client.get("/price/BOOM-1")
    assert r.status_code == 502
    assert r.get_json()["sku"] == "BOOM-1"
