"""Add checksum to inspection_photos for idempotent uploads.

Revision: 016_media_checksum
Down revision: 015_backfill_inspection_checklist_version
"""
from alembic import op

revision = '016_media_checksum'
down_revision = '015_backfill_inspection_checklist_version'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TABLE inspection_photos ADD COLUMN IF NOT EXISTS checksum VARCHAR(64)")
    op.execute(
        """
        DO $$
        BEGIN
            IF NOT EXISTS (
                SELECT 1 FROM pg_constraint
                WHERE conname = 'uq_inspection_photos_answer_checksum'
            ) THEN
                ALTER TABLE inspection_photos
                    ADD CONSTRAINT uq_inspection_photos_answer_checksum
                    UNIQUE (answer_id, checksum);
            END IF;
        END $$;
        """
    )


def downgrade() -> None:
    op.execute(
        "ALTER TABLE inspection_photos DROP CONSTRAINT IF EXISTS uq_inspection_photos_answer_checksum"
    )
    op.execute("ALTER TABLE inspection_photos DROP COLUMN IF EXISTS checksum")
