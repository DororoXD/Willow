"""API smoke tests that don't need Firebase."""
from app import create_app
from app.config import TestConfig


def client():
    return create_app(TestConfig).test_client()


def test_health():
    r = client().get("/api/health")
    assert r.status_code == 200 and r.get_json()["status"] == "ok"


def test_auth_required():
    r = client().get("/api/tasks")
    assert r.status_code == 401


def test_cbi_questions():
    r = client().get("/api/assessment/cbi/questions", headers={"Authorization": "Bearer dev-test"})
    data = r.get_json()
    assert r.status_code == 200 and len(data["questions"]) == 6 and len(data["scale"]) == 5
