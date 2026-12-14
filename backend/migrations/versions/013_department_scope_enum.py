"""Legacy revision, superseded by 000_full_schema.

Схема создаётся целиком в baseline-миграции 000_full_schema; эта ревизия
оставлена в цепочке только для совместимости истории и существующих БД."""

revision = '013_department_scope_enum'
down_revision = '012_user_role_department'
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass
