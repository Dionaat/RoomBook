
import hashlib
import secrets
from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pwdlib import PasswordHash
from sqlalchemy import select
from sqlalchemy.orm import Session as DBSession

from backend.database import get_db
from backend.models import User, Session, utc_now
from backend.schemas import LoginRequest, TokenResponse, UserResponse


router = APIRouter(prefix="/auth", tags=["Авторизация"])

security = HTTPBearer(auto_error=False)
password_hasher = PasswordHash.recommended()


def hash_password(password: str) -> str:
    return password_hasher.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    return password_hasher.verify(password, password_hash)


def generate_token() -> str:
    return secrets.token_urlsafe(32)


def hash_token(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def get_current_session(
    credentials: HTTPAuthorizationCredentials = Depends(security),
    db: DBSession = Depends(get_db)
):
    if credentials is None:
        raise HTTPException(
            status_code=401,
            detail="Необходима авторизация"
        )

    session = db.scalar(
        select(Session).where(
            Session.token_hash == hash_token(credentials.credentials)
        )
    )

    if session is None or session.expires_at <= utc_now():
        raise HTTPException(
            status_code=401,
            detail="Сессия недействительна или истекла"
        )

    return session


def get_current_user(
    session: Session = Depends(get_current_session),
    db: DBSession = Depends(get_db)
):
    user = db.get(User, session.user_id)

    if user is None:
        raise HTTPException(
            status_code=401,
            detail="Пользователь не найден"
        )

    return user


@router.post("/login", response_model=TokenResponse)
def login(
    data: LoginRequest,
    db: DBSession = Depends(get_db)
):
    user = db.scalar(
        select(User).where(User.login == data.login)
    )

    if user is None or not verify_password(
        data.password, user.password_hash
    ):
        raise HTTPException(
            status_code=401,
            detail="Неверный логин или пароль"
        )

    token = generate_token()

    session = Session(
        user_id=user.id,
        token_hash=hash_token(token),
        expires_at=utc_now() + timedelta(hours=24)
    )

    db.add(session)
    db.commit()

    return TokenResponse(access_token=token)


@router.get("/me", response_model=UserResponse)
def me(user: User = Depends(get_current_user)):
    return user


@router.post("/logout")
def logout(
    session: Session = Depends(get_current_session),
    db: DBSession = Depends(get_db)
):
    db.delete(session)
    db.commit()

    return {"message": "Выход выполнен"}
