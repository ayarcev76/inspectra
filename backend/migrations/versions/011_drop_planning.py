"""Legacy revision, superseded by 000_full_schema.

Схема создаётся целиком в baseline-миграции 000_full_schema; эта ревизия
оставлена в цепочке только для совместимости истории и существующих БД."""

revision = '011_drop_planning'
down_revision = '010_timestamps_to_tz'
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass
