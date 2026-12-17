"""Each test owns a fresh application and an in-memory database."""

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.db.base import Base
from app.db.session import get_db
from app.main import create_app
from app.services.notifications import dispatcher
from app.services.notifications.senders import LogPushSender


@pytest.fixture
def api(monkeypatch):
    # StaticPool shares the same SQLite database across TestClient worker threads.
    engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine)

    def test_session():
        with Session(engine, autoflush=False) as session:
            yield session

    app = create_app()
    app.dependency_overrides[get_db] = test_session
    monkeypatch.setattr(dispatcher, "get_push_sender", LogPushSender)
    try:
        with TestClient(app) as client:
            yield client
    finally:
        engine.dispose()


@pytest.fixture
def registration():
    return {
        "full_name": "Test Patient",
        "phone": "+12025550101",
        "password": "fixture-only",
        "age": 68,
        "gender": "Female",
        "blood_group": "A+",
        "address": "Example Street",
        "allergies": ["Example allergen"],
        "emergency_contact_name": "Test Contact",
        "emergency_contact_relation": "Family",
        "emergency_contact_phone": "+12025550102",
    }


@pytest.fixture
def patient(api, registration):
    response = api.post("/api/v1/auth/register/elderly", json=registration)
    assert response.status_code == 201, response.text
    token = response.json()
    api.headers["Authorization"] = "Bearer " + token["access_token"]
    return token
