"""Create InspectionSource enum

Revision ID: 007_inspection_source
Revises: 006_missing_enums
Create Date: 2026-12-09

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '007_inspection_source'
down_revision = '006_missing_enums'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("""
        DO $$ BEGIN
            CREATE TYPE "InspectionSource" AS ENUM ('web', 'mobile', 'api');
        EXCEPTION WHEN duplicate_object THEN null;
        END $$;
    """)


def downgrade() -> None:
    op.execute('DROP TYPE IF EXISTS "InspectionSource"')
