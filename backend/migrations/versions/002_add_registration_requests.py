"""Legacy revision, superseded by 000_full_schema.

Схема создаётся целиком в baseline-миграции 000_full_schema; эта ревизия
оставлена в цепочке только для совместимости истории и существующих БД."""

revision = '002_add_registration_requests'
down_revision = '001_base'
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass
