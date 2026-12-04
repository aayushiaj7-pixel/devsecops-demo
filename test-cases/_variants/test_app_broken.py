import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "app"))


@pytest.fixture()
def client(tmp_path, monkeypatch):
    monkeypatch.setenv("APP_SECRET_KEY", "test-only-key")
    monkeypatch.setenv("DB_PATH", str(tmp_path / "test.db"))
    from main import create_app

    return create_app().test_client()


def test_health(client):
    r = client.get("/health")
    assert r.status_code == 201  # TC-P03: deliberately broken test
    assert r.get_json() == {"status": "ok"}


def test_search_finds_product(client):
    r = client.get("/search?q=Lap")
    assert b"Laptop" in r.data


def test_search_escapes_input(client):
    r = client.get("/search?q=<script>alert(1)</script>")
    assert b"<script>" not in r.data


def test_greet_escapes_input(client):
    r = client.get("/greet?name=<b>x</b>")
    assert b"<b>" not in r.data


def test_register_rejects_short_password(client):
    r = client.post("/register", data={"username": "a", "password": "short"})
    assert r.status_code == 400


def test_register_ok(client):
    r = client.post("/register", data={"username": "asha", "password": "longenough1"})
    assert r.status_code == 201


def test_refuses_to_start_without_secret(monkeypatch):
    monkeypatch.delenv("APP_SECRET_KEY", raising=False)
    from main import create_app

    with pytest.raises(RuntimeError):
        create_app()
