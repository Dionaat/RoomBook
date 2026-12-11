
from fastapi import FastAPI

from backend.database import Base, engine
from backend import models

from backend.auth import router as auth_router
from backend.rooms import router as rooms_router
from backend.bookings import router as bookings_router


Base.metadata.create_all(bind=engine)


app = FastAPI(
    title="RoomBook API",
    description="Сервис бронирования аудиторий",
    version="1.0.0"
)


@app.get("/")
def root():
    return {
        "message": "RoomBook API",
        "status": "online"
    }


app.include_router(auth_router)
app.include_router(rooms_router)
app.include_router(bookings_router)
