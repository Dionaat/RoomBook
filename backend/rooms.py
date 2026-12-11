
from fastapi import APIRouter, Depends, HTTPException, Query, Response
from sqlalchemy import select, or_
from sqlalchemy.orm import Session as DBSession

from backend.database import get_db
from backend.models import Room, User, Booking
from backend.auth import get_current_user
from backend.schemas import (
    RoomCreate,
    RoomUpdate,
    RoomResponse,
    RoomDetail,
    RoomPage,
    BookingResponse
)


router = APIRouter(prefix="/rooms", tags=["Аудитории"])


def get_owned_room(room_id, user, db):
    room = db.scalar(
        select(Room).where(
            Room.id == room_id,
            Room.owner_id == user.id
        )
    )

    if room is None:
        raise HTTPException(
            status_code=404,
            detail="Аудитория не найдена"
        )

    return room


@router.get("", response_model=RoomPage)
def get_rooms(
    search: str = "",
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=10, ge=1, le=100),
    user: User = Depends(get_current_user),
    db: DBSession = Depends(get_db)
):
    query = select(Room).where(Room.owner_id == user.id)

    if search.strip():
        pattern = f"%{search.strip()}%"
        query = query.where(
            or_(
                Room.name.ilike(pattern),
                Room.building.ilike(pattern)
            )
        )

    query = (
        query
        .order_by(Room.name, Room.id)
        .offset((page - 1) * page_size)
        .limit(page_size + 1)
    )

    rooms = list(db.scalars(query).all())

    has_more = len(rooms) > page_size

    return RoomPage(
        items=[
            RoomResponse.model_validate(room)
            for room in rooms[:page_size]
        ],
        page=page,
        page_size=page_size,
        has_more=has_more
    )



@router.get("/{room_id}", response_model=RoomDetail)
def get_room(
    room_id: int,
    user: User = Depends(get_current_user),
    db: DBSession = Depends(get_db)
):
    room = get_owned_room(room_id, user, db)

    bookings = db.scalars(
        select(Booking)
        .where(Booking.room_id == room.id)
        .order_by(Booking.start_at, Booking.id)
    ).all()

    result = RoomResponse.model_validate(room).model_dump()

    return RoomDetail(
        **result,
        bookings=[
            BookingResponse(
                id=booking.id,
                room_id=booking.room_id,
                start_at=booking.start_at,
                end_at=booking.end_at,
                purpose=booking.purpose,
                created_at=booking.created_at,
                teacher_name=user.login
            )
            for booking in bookings
        ]
    )



@router.post("", response_model=RoomResponse, status_code=201)
def create_room(
    data: RoomCreate,
    user: User = Depends(get_current_user),
    db: DBSession = Depends(get_db)
):
    room = Room(
        owner_id=user.id,
        **data.model_dump()
    )

    db.add(room)
    db.commit()
    db.refresh(room)

    return room


@router.patch("/{room_id}", response_model=RoomResponse)
def update_room(
    room_id: int,
    data: RoomUpdate,
    user: User = Depends(get_current_user),
    db: DBSession = Depends(get_db)
):
    room = get_owned_room(room_id, user, db)

    changes = data.model_dump(exclude_unset=True)

    for field, value in changes.items():
        if value is None:
            raise HTTPException(
                status_code=422,
                detail=[
                    {
                        "loc": ["body", field],
                        "msg": "Поле не может быть пустым",
                        "type": "value_error"
                    }
                ]
            )

        setattr(room, field, value)

    db.commit()
    db.refresh(room)

    return room


@router.delete("/{room_id}", status_code=204)
def delete_room(
    room_id: int,
    user: User = Depends(get_current_user),
    db: DBSession = Depends(get_db)
):
    room = get_owned_room(room_id, user, db)

    db.delete(room)
    db.commit()

    return Response(status_code=204)
