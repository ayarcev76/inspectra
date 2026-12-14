"""Legacy revision, superseded by 000_full_schema.

Схема создаётся целиком в baseline-миграции 000_full_schema; эта ревизия
оставлена в цепочке только для совместимости истории и существующих БД."""

revision = '007_inspection_source'
down_revision = '006_missing_enums'
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass
