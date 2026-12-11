
import os
import sqlite3
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def run_alembic(env, *args):
    subprocess.run(
        [sys.executable, "-m", "alembic", *args],
        cwd=ROOT,
        env=env,
        check=True
    )


def test_migration_preserves_data(tmp_path):
    database = tmp_path / "migration_test.db"

    env = os.environ.copy()
    env["DATABASE_URL"] = (
        f"sqlite:///{database.as_posix()}"
    )

    # Создаём первую версию базы.
    run_alembic(env, "upgrade", "+1")

    with sqlite3.connect(database) as db:
        db.execute("""
            INSERT INTO users
                (id, login, password_hash)
            VALUES
                (1, 'migration_user', 'test_hash')
        """)

        db.execute("""
            INSERT INTO rooms
                (id, owner_id, name, building,
                 capacity, created_at, updated_at)
            VALUES
                (10, 1, 'Аудитория 777',
                 'Главный корпус', 40,
                 '2026-01-01 10:00:00',
                 '2026-01-01 10:00:00')
        """)

        db.commit()

    # Обновляем до актуальной версии.
    run_alembic(env, "upgrade", "head")

    with sqlite3.connect(database) as db:
        room = db.execute("""
            SELECT id, owner_id, name,
                   building, capacity, equipment
            FROM rooms
            WHERE id = 10
        """).fetchone()

        assert room == (
            10,
            1,
            "Аудитория 777",
            "Главный корпус",
            40,
            "Не указано"
        )

        db.execute("""
            INSERT INTO rooms
                (id, owner_id, name, building,
                 capacity, equipment,
                 created_at, updated_at)
            VALUES
                (11, 1, 'Аудитория 778',
                 'Главный корпус', 25, 'Проектор',
                 '2026-01-01 10:00:00',
                 '2026-01-01 10:00:00')
        """)

        db.commit()

        equipment = db.execute("""
            SELECT equipment
            FROM rooms
            WHERE id = 11
        """).fetchone()

        assert equipment == ("Проектор",)
