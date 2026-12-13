"""Convert all timestamp columns to timezone-aware.

The TimestampMixin was changed from DateTime to DateTime(timezone=True).
This migration converts existing timestamp columns to timestamp with time zone.

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '010_timestamps_to_tz'
down_revision = '009_make_checklist_id_nullable'
branch_labels = None
depends_on = None

# Tables that have timestamp columns from TimestampMixin
TIMESTAMP_TABLES = [
    'users',
    'organizations',
    'enterprises',
    'sub_departments',
    'checklists',
    'checklist_sections',
    'checklist_items',
    'checklist_normative_refs',
    'checklist_item_flags',
    'checklist_item_time_estimates',
    'global_safety_rules',
    'inspections',
    'inspection_checklists',
    'inspection_item_answers',
    'inspection_photos',
    'inspection_assignments',
    'monthly_plans',
    'monthly_plan_items',
    'registration_requests',
    'user_roles',
]


def upgrade() -> None:
    for table in TIMESTAMP_TABLES:
        # Convert created_at
        op.execute(
            f"ALTER TABLE {table} ALTER COLUMN created_at TYPE timestamp with time zone USING created_at AT TIME ZONE 'UTC'"
        )
        # Convert updated_at
        op.execute(
            f"ALTER TABLE {table} ALTER COLUMN updated_at TYPE timestamp with time zone USING updated_at AT TIME ZONE 'UTC'"
        )
        # Set server defaults
        op.execute(
            f"ALTER TABLE {table} ALTER COLUMN created_at SET DEFAULT now()"
        )
        op.execute(
            f"ALTER TABLE {table} ALTER COLUMN updated_at SET DEFAULT now()"
        )


def downgrade() -> None:
    for table in TIMESTAMP_TABLES:
        op.execute(
            f"ALTER TABLE {table} ALTER COLUMN created_at TYPE timestamp without time zone USING created_at AT TIME ZONE 'UTC'"
        )
        op.execute(
            f"ALTER TABLE {table} ALTER COLUMN updated_at TYPE timestamp without time zone USING updated_at AT TIME ZONE 'UTC'"
        )
