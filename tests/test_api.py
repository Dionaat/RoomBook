
import pytest

from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import sessionmaker

from backend.main import app
from backend.database import Base, get_db
from backend.models import User, Room
from backend.auth import hash_password


@pytest.fixture
def client(tmp_path):
    db_path = tmp_path / "test.db"

    engine = create_engine(
        f"sqlite:///{db_path}",
        connect_args={"check_same_thread": False}
    )

    @event.listens_for(engine, "connect")
    def enable_foreign_keys(connection, record):
        cursor = connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    TestingSession = sessionmaker(bind=engine)

    Base.metadata.create_all(bind=engine)

    with TestingSession() as db:
        user1 = User(
            login="teacher1",
            password_hash=hash_password("Test123")
        )

        user2 = User(
            login="teacher2",
            password_hash=hash_password("Test456")
        )

        db.add_all([user1, user2])
        db.flush()

        db.add_all([
            Room(
                owner_id=user1.id,
                name="Аудитория 101",
                building="Главный корпус",
                capacity=30
            ),
            Room(
                owner_id=user2.id,
                name="Аудитория 201",
                building="Второй корпус",
                capacity=40
            )
        ])

        db.commit()

    def override_get_db():
        db = TestingSession()

        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db

    try:
        with TestClient(app) as test_client:
            yield test_client
    finally:
        app.dependency_overrides.clear()
        engine.dispose()


def login(client, username="teacher1", password="Test123"):
    response = client.post(
        "/auth/login",
        json={
            "login": username,
            "password": password
        }
    )

    assert response.status_code == 200

    token = response.json()["access_token"]

    return {"Authorization": f"Bearer {token}"}


def test_login(client):
    headers = login(client)

    response = client.get(
        "/auth/me",
        headers=headers
    )

    assert response.status_code == 200
    assert response.json()["login"] == "teacher1"


def test_invalid_password(client):
    response = client.post(
        "/auth/login",
        json={
            "login": "teacher1",
            "password": "wrong"
        }
    )

    assert response.status_code == 401


def test_unauthorized_access(client):
    response = client.get("/rooms")

    assert response.status_code == 401


def test_account_isolation(client):
    headers1 = login(client)

    headers2 = login(
        client,
        "teacher2",
        "Test456"
    )

    response = client.get(
        "/rooms",
        headers=headers1
    )

    assert response.status_code == 200

    rooms = response.json()["items"]

    assert len(rooms) == 1
    assert rooms[0]["name"] == "Аудитория 101"

    room_id = rooms[0]["id"]

    response = client.get(
        f"/rooms/{room_id}",
        headers=headers2
    )

    assert response.status_code == 404


def test_room_crud(client):
    headers = login(client)

    response = client.post(
        "/rooms",
        headers=headers,
        json={
            "name": "Аудитория 500",
            "building": "Третий корпус",
            "capacity": 35
        }
    )

    assert response.status_code == 201

    room_id = response.json()["id"]

    response = client.patch(
        f"/rooms/{room_id}",
        headers=headers,
        json={"capacity": 50}
    )

    assert response.status_code == 200
    assert response.json()["capacity"] == 50

    response = client.get(
        f"/rooms/{room_id}",
        headers=headers
    )

    assert response.status_code == 200
    assert response.json()["name"] == "Аудитория 500"

    response = client.delete(
        f"/rooms/{room_id}",
        headers=headers
    )

    assert response.status_code == 204

    response = client.get(
        f"/rooms/{room_id}",
        headers=headers
    )

    assert response.status_code == 404


def test_booking_conflict(client):
    headers = login(client)

    rooms = client.get(
        "/rooms",
        headers=headers
    ).json()["items"]

    room_id = rooms[0]["id"]

    booking = {
        "start_at": "2030-01-10T10:00:00Z",
        "end_at": "2030-01-10T12:00:00Z",
        "purpose": "Практическое занятие"
    }

    url = f"/rooms/{room_id}/bookings"

    response = client.post(
        url,
        headers=headers,
        json=booking
    )

    assert response.status_code == 201
    assert response.json()["teacher_name"] == "teacher1"

    response = client.post(
        url,
        headers=headers,
        json=booking
    )

    assert response.status_code == 409


def test_adjacent_booking(client):
    headers = login(client)

    rooms = client.get(
        "/rooms",
        headers=headers
    ).json()["items"]

    room_id = rooms[0]["id"]

    url = f"/rooms/{room_id}/bookings"

    for start, end in [(10, 12), (12, 14)]:
        response = client.post(
            url,
            headers=headers,
            json={
                "start_at": f"2030-01-10T{start}:00:00Z",
                "end_at": f"2030-01-10T{end}:00:00Z",
                "purpose": "Занятие"
            }
        )

        assert response.status_code == 201


def test_logout(client):
    headers = login(client)

    response = client.post(
        "/auth/logout",
        headers=headers
    )

    assert response.status_code == 200

    response = client.get(
        "/auth/me",
        headers=headers
    )

    assert response.status_code == 401
