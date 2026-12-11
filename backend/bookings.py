
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, text
from sqlalchemy.orm import Session as DBSession

from backend.database import get_db
from backend.models import Booking, User
from backend.auth import get_current_user
from backend.rooms import get_owned_room
from backend.schemas import BookingCreate, BookingResponse


router = APIRouter(
    prefix="/rooms",
    tags=["Бронирования"]
)


def normalize_datetime(value: datetime) -> datetime:
    if value.tzinfo is not None:
        return value.astimezone(
            timezone.utc
        ).replace(tzinfo=None)

    return value


@router.post(
    "/{room_id}/bookings",
    response_model=BookingResponse,
    status_code=201
)
def create_booking(
    room_id: int,
    data: BookingCreate,
    user: User = Depends(get_current_user),
    db: DBSession = Depends(get_db)
):
    start = normalize_datetime(data.start_at)
    end = normalize_datetime(data.end_at)

    if end <= start:
        raise HTTPException(
            status_code=422,
            detail=[
                {
                    "loc": ["body", "end_at"],
                    "msg": "Окончание должно быть позже начала",
                    "type": "value_error"
                }
            ]
        )

    user_id = user.id

    db.rollback()

    try:
        # Блокируем конкурирующие операции записи SQLite.
        db.execute(text("BEGIN IMMEDIATE"))

        current_user = db.get(User, user_id)

        if current_user is None:
            raise HTTPException(
                status_code=401,
                detail="Пользователь не найден"
            )

        room = get_owned_room(
            room_id, current_user, db
        )

        conflict = db.scalar(
            select(Booking).where(
                Booking.room_id == room.id,
                Booking.start_at < end,
                Booking.end_at > start
            ).limit(1)
        )

        if conflict is not None:
            raise HTTPException(
                status_code=409,
                detail="Аудитория уже занята в выбранное время"
            )

        booking = Booking(
            room_id=room.id,
            start_at=start,
            end_at=end,
            purpose=data.purpose
        )

        db.add(booking)
        db.commit()
        db.refresh(booking)

        return BookingResponse(
            id=booking.id,
            room_id=booking.room_id,
            start_at=booking.start_at,
            end_at=booking.end_at,
            purpose=booking.purpose,
            created_at=booking.created_at,
            teacher_name=current_user.login
        )

    except Exception:
        db.rollback()
        raise
