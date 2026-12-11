# Схема базы данных RoomBook

```mermaid
erDiagram
    USERS ||--o{ SESSIONS : has
    USERS ||--o{ ROOMS : owns
    ROOMS ||--o{ BOOKINGS : contains

    USERS {
        int id PK
        string login UK
        string password_hash
    }

    SESSIONS {
        int id PK
        int user_id FK
        string token_hash UK
        datetime expires_at
    }

    ROOMS {
        int id PK
        int owner_id FK
        string name
        string building
        int capacity
        string equipment
        datetime created_at
        datetime updated_at
    }

    BOOKINGS {
        int id PK
        int room_id FK
        datetime start_at
        datetime end_at
        string purpose
        datetime created_at
    }
```