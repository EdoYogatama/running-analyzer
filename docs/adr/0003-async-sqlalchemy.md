# Async SQLAlchemy 2.0 with asyncpg

Reasons: FastAPI handles async endpoints natively, sync database calls would block event loop or run in a thread pool, and current async-first auth libraries tend to expect and AsyncSession
Consequences: code must use await, and Alembic migrations run through a sync-style runner (we'll handle that in phase 1)
