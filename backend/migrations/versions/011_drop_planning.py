"""Drop planning tables (monthly plans and inspection assignments).

The "Планирование" (planning) feature was removed from both frontend and
backend. This migration drops the associated tables and the unused
`assignmentstatus` enum type.

Dropped objects:
    - monthly_plan_items
    - monthly_plans
    - inspection_assignments (+ its indexes)
    - assignmentstatus enum
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '011_drop_planning'
down_revision = '010_timestamps_to_tz'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # CASCADE drops dependent indexes/constraints automatically.
    op.execute('DROP TABLE IF EXISTS monthly_plan_items CASCADE')
    op.execute('DROP TABLE IF EXISTS monthly_plans CASCADE')
    op.execute('DROP TABLE IF EXISTS inspection_assignments CASCADE')
    op.execute('DROP TYPE IF EXISTS assignmentstatus')


def downgrade() -> None:
    sa.Enum(
        'planned', 'in_progress', 'completed', 'cancelled', name='assignmentstatus'
    ).create(op.get_bind())

    # --- inspection_assignments ---
    op.create_table(
        'inspection_assignments',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('inspection_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('inspections.id'), nullable=True, unique=True),
        sa.Column('inspector_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id'), nullable=False),
        sa.Column('enterprise_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('enterprises.id'), nullable=False),
        sa.Column('department_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('checklist_type_code', postgresql.ENUM('repair', 'hot_work', 'work_at_height', 'gas_dangerous', 'earth_work', 'lifting', 'electrical', 'workspace', name='checklisttype', create_type=False), nullable=False),
        sa.Column('planned_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('completed_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('status', postgresql.ENUM('draft', 'in_progress', 'completed', 'submitted', 'archived', name='inspectionstatus', create_type=False), nullable=False, server_default='draft'),
        sa.Column('month', sa.Integer(), nullable=False),
        sa.Column('year', sa.Integer(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_index('ix_inspection_assignments_inspector_id', 'inspection_assignments', ['inspector_id'])
    op.create_index('ix_inspection_assignments_enterprise_id', 'inspection_assignments', ['enterprise_id'])

    # --- monthly_plans ---
    op.create_table(
        'monthly_plans',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('year', sa.Integer(), nullable=False),
        sa.Column('month', sa.Integer(), nullable=False),
        sa.Column('status', postgresql.ENUM('draft', 'in_progress', 'completed', 'submitted', 'archived', name='inspectionstatus', create_type=False), nullable=False, server_default='draft'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
    )

    # --- monthly_plan_items ---
    op.create_table(
        'monthly_plan_items',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('plan_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('monthly_plans.id'), nullable=False),
        sa.Column('checklist_type_code', postgresql.ENUM('repair', 'hot_work', 'work_at_height', 'gas_dangerous', 'earth_work', 'lifting', 'electrical', 'workspace', name='checklisttype', create_type=False), nullable=False),
        sa.Column('planned_count', sa.Integer(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
