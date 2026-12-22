"""Удаление статуса инспекции «Отправлена» (submitted).

Существующие инспекции со статусом submitted переводятся в completed,
после чего enum InspectionStatus пересоздаётся без значения submitted.

Revision: 030_remove_submitted_status
Down revision: 029_recalculate_scores
"""
from alembic import op

revision = '030_remove_submitted_status'
down_revision = '029_recalculate_scores'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        UPDATE inspections
        SET status = 'completed',
            completed_at = COALESCE(completed_at, submitted_at)
        WHERE status = 'submitted'
        """
    )
    op.execute(
        """
        UPDATE inspection_checklists
        SET status = 'completed'
        WHERE status = 'submitted'
        """
    )

    op.execute('ALTER TYPE "InspectionStatus" RENAME TO "InspectionStatus_old"')
    op.execute(
        """
        CREATE TYPE "InspectionStatus" AS ENUM (
            'draft', 'in_progress', 'completed', 'archived'
        )
        """
    )
    op.execute(
        """
        ALTER TABLE inspections
        ALTER COLUMN status TYPE "InspectionStatus"
        USING status::text::"InspectionStatus"
        """
    )
    op.execute(
        """
        ALTER TABLE inspection_checklists
        ALTER COLUMN status TYPE "InspectionStatus"
        USING status::text::"InspectionStatus"
        """
    )
    op.execute('DROP TYPE "InspectionStatus_old"')


def downgrade() -> None:
    op.execute(
        'ALTER TYPE "InspectionStatus" ADD VALUE IF NOT EXISTS \'submitted\' BEFORE \'archived\''
    )
