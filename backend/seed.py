
import os
from datetime import timedelta

from sqlalchemy import select

from backend.database import SessionLocal, Base, engine
from backend.models import User, Room, Booking, utc_now
from backend.auth import hash_password


def seed():
    Base.metadata.create_all(bind=engine)

    accounts = [
        {
            "login": "Serov",
            "old_login": "student1",
            "password": os.environ["SEROV_PASSWORD"],
            "rooms": [
                ("Аудитория 101", "Главный корпус", 30),
                ("Аудитория 102", "Главный корпус", 45),
                ("Аудитория 103", "Второй корпус", 20),
            ]
        },
        {
            "login": "Degtyarov",
            "old_login": "student2",
            "password": os.environ["DEGTYAROV_PASSWORD"],
            "rooms": [
                ("Аудитория 201", "Главный корпус", 25),
                ("Аудитория 202", "Второй корпус", 60),
                ("Аудитория 203", "Второй корпус", 15),
            ]
        },
        {
            "login": "Braylya",
            "old_login": None,
            "password": os.environ["BRAYLYA_PASSWORD"],
            "rooms": [
                ("Аудитория 301", "Главный корпус", 40),
                ("Аудитория 302", "Третий корпус", 25),
                ("Аудитория 303", "Третий корпус", 35),
            ]
        },
        {
            "login": "Lozina",
            "old_login": None,
            "password": os.environ["LOZINA_PASSWORD"],
            "rooms": [
                ("Аудитория 401", "Второй корпус", 30),
                ("Аудитория 402", "Главный корпус", 50),
                ("Аудитория 403", "Третий корпус", 20),
            ]
        }
    ]

    with SessionLocal() as db:
        for account in accounts:
            user = db.scalar(
                select(User).where(
                    User.login == account["login"]
                )
            )

            if user is None and account["old_login"]:
                user = db.scalar(
                    select(User).where(
                        User.login == account["old_login"]
                    )
                )

            if user is None:
                user = User(
                    login=account["login"],
                    password_hash=hash_password(
                        account["password"]
                    )
                )
                db.add(user)
            else:
                user.login = account["login"]
                user.password_hash = hash_password(
                    account["password"]
                )

            db.flush()

            for index, room_data in enumerate(account["rooms"]):
                name, building, capacity = room_data

                room = db.scalar(
                    select(Room).where(
                        Room.owner_id == user.id,
                        Room.name == name
                    )
                )

                if room is not None:
                    continue

                room = Room(
                    owner_id=user.id,
                    name=name,
                    building=building,
                    capacity=capacity
                )

                db.add(room)
                db.flush()

                if index == 0:
                    start = (
                        utc_now() + timedelta(days=1)
                    ).replace(
                        hour=10,
                        minute=0,
                        second=0,
                        microsecond=0
                    )

                    booking = Booking(
                        room_id=room.id,
                        start_at=start,
                        end_at=start + timedelta(hours=2),
                        purpose="Учебная консультация"
                    )

                    db.add(booking)

        db.commit()

    print("Все четыре аккаунта преподавателей готовы")


if __name__ == "__main__":
    seed()
