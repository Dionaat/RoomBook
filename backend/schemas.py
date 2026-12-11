
from datetime import datetime

from pydantic import BaseModel, Field, ConfigDict


class LoginRequest(BaseModel):
    login: str = Field(min_length=1, max_length=100)
    password: str = Field(min_length=1, max_length=255)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    login: str


class RoomCreate(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    building: str = Field(min_length=1, max_length=100)
    capacity: int = Field(gt=0)
    equipment: str = Field(default="Не указано", max_length=255)

class RoomUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=100)
    building: str | None = Field(default=None, min_length=1, max_length=100)
    capacity: int | None = Field(default=None, gt=0)
    equipment: str | None = Field(default=None, max_length=255)

class BookingCreate(BaseModel):
    start_at: datetime
    end_at: datetime
    purpose: str = Field(min_length=1, max_length=255)


class BookingResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    room_id: int
    start_at: datetime
    end_at: datetime
    purpose: str
    created_at: datetime
    teacher_name: str


class RoomResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    owner_id: int
    name: str
    building: str
    capacity: int
    created_at: datetime
    updated_at: datetime
    equipment: str

class RoomDetail(RoomResponse):
    bookings: list[BookingResponse] = Field(default_factory=list)


class RoomPage(BaseModel):
    items: list[RoomResponse]
    page: int
    page_size: int
    has_more: bool

