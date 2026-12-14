"""Legacy revision, superseded by 000_full_schema.

Схема создаётся целиком в baseline-миграции 000_full_schema; эта ревизия
оставлена в цепочке только для совместимости истории и существующих БД."""

revision = '008_add_inspection_number_location'
down_revision = ('007_switch_scope_enum', '007_inspection_source')
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass
