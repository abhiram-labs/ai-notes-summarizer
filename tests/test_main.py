import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from fastapi.testclient import TestClient

from main import app

client = TestClient(app)


def test_home_endpoint():
    response = client.get("/")

    assert response.status_code == 200
    assert response.json() == {
        "message": "AI Notes Summarizer API",
        "version": "local",
    }


def test_frontend_endpoint():
    response = client.get("/app")

    assert response.status_code == 200
    assert "text/html" in response.headers["content-type"]
