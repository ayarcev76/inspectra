"""Baseline: полная схема из SQLAlchemy-моделей.

Создаёт все таблицы, enum-типы, индексы и ограничения, соответствующие
актуальным моделям. Исторические ревизии 001–013 после неё являются no-op,
а 014_schema_reconciliation остаётся идемпотентной доводкой для БД, которые
были обновлены старым путём.

Down revision: None
"""
from alembic import op

revision = '000_full_schema'
down_revision = None
branch_labels = None
depends_on = None


def _metadata():
    # Импорт регистрирует все модели в Base.metadata
    import src.models  # noqa: F401
    from src.models.base import Base

    return Base.metadata


def upgrade() -> None:
    # Идентификаторы ревизий длиннее 32 символов (например,
    # 008_add_inspection_number_location), поэтому расширяем колонку.
    op.execute("ALTER TABLE alembic_version ALTER COLUMN version_num TYPE VARCHAR(64)")

    bind = op.get_bind()
    _metadata().create_all(bind=bind)


def downgrade() -> None:
    bind = op.get_bind()
    _metadata().drop_all(bind=bind)
