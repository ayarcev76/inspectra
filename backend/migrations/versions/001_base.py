"""Add base tables

Revision ID: 001_base
Revises:
Create Date: 2026-11-20

Все базовые таблицы продукта Inspectra.
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '001_base'
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    # --- ENUM types ---
    sa.Enum('admin', 'inspector', 'coordinator', 'scheduler', name='userrole').create(op.get_bind())
    sa.Enum('repair', 'hot_work', 'work_at_height', 'gas_dangerous', 'earth_work', 'lifting', 'electrical', 'workspace', name='checklisttype').create(op.get_bind())
    sa.Enum('draft', 'in_progress', 'completed', 'submitted', 'archived', name='inspectionstatus').create(op.get_bind())
    sa.Enum('pass', 'fail', 'na', name='answerstatus').create(op.get_bind())
    sa.Enum('not_required', 'no_data', name='natype').create(op.get_bind())
    sa.Enum('planned', 'in_progress', 'completed', 'cancelled', name='assignmentstatus').create(op.get_bind())

    # --- users ---
    op.create_table(
        'users',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('email', sa.String(255), nullable=False, unique=True, index=True),
        sa.Column('password_hash', sa.String(255), nullable=False),
        sa.Column('full_name', sa.String(255), nullable=False),
        sa.Column('manager_email', sa.String(255), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- user_roles ---
    op.create_table(
        'user_roles',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('user_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id'), nullable=False),
        sa.Column('enterprise_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('role', postgresql.ENUM('admin', 'inspector', 'coordinator', 'scheduler', name='userrole', create_type=False), nullable=False),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
        sa.UniqueConstraint('user_id', 'role', 'enterprise_id', name='uq_user_role_enterprise'),
    )

    # --- checklists ---
    op.create_table(
        'checklists',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('type', postgresql.ENUM('repair', 'hot_work', 'work_at_height', 'gas_dangerous', 'earth_work', 'lifting', 'electrical', 'workspace', name='checklisttype', create_type=False), nullable=False),
        sa.Column('version', sa.Integer(), nullable=False, server_default='1'),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('enterprise_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- checklist_sections ---
    op.create_table(
        'checklist_sections',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('checklist_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('checklists.id'), nullable=False),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('order_index', sa.Integer(), nullable=False),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- checklist_items ---
    op.create_table(
        'checklist_items',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('section_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('checklist_sections.id'), nullable=False),
        sa.Column('question', sa.Text(), nullable=False),
        sa.Column('order_index', sa.Integer(), nullable=False),
        sa.Column('category', sa.String(100), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- checklist_normative_refs ---
    op.create_table(
        'checklist_normative_refs',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('item_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('checklist_items.id'), nullable=False),
        sa.Column('normative_doc', sa.String(200), nullable=False),
        sa.Column('normative_clause', sa.String(50), nullable=False),
        sa.Column('normative_text', sa.Text(), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- checklist_item_flags ---
    op.create_table(
        'checklist_item_flags',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('item_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('checklist_items.id'), nullable=False, unique=True),
        sa.Column('stop_work', sa.Boolean(), nullable=False, server_default='false'),
        sa.Column('gross_violation', sa.Boolean(), nullable=False, server_default='false'),
        sa.Column('safety_rule', sa.Text(), nullable=True),
        sa.Column('photo_required', sa.Boolean(), nullable=False, server_default='false'),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- checklist_item_time_estimates ---
    op.create_table(
        'checklist_item_time_estimates',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('item_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('checklist_items.id'), nullable=False, unique=True),
        sa.Column('estimated_seconds', sa.Integer(), nullable=False, server_default='15'),
        sa.Column('weight', sa.Float(), nullable=False, server_default='1.0'),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- enterprises ---
    op.create_table(
        'enterprises',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('address', sa.Text(), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('coordinator_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- sub_departments ---
    op.create_table(
        'sub_departments',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('enterprise_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('enterprises.id'), nullable=False),
        sa.Column('parent_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('sub_departments.id'), nullable=True),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('order_index', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- inspections ---
    op.create_table(
        'inspections',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('enterprise_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('enterprises.id'), nullable=False),
        sa.Column('department_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('primary_inspector_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id'), nullable=False),
        sa.Column('secondary_inspector_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('work_order_no', sa.String(100), nullable=True),
        sa.Column('checklist_types', postgresql.ARRAY(sa.String()), nullable=False),
        sa.Column('status', postgresql.ENUM('draft', 'in_progress', 'completed', 'submitted', 'archived', name='inspectionstatus', create_type=False), nullable=False, server_default='draft'),
        sa.Column('started_at', sa.DateTime(), nullable=True),
        sa.Column('completed_at', sa.DateTime(), nullable=True),
        sa.Column('submitted_at', sa.DateTime(), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- inspection_checklists ---
    op.create_table(
        'inspection_checklists',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('inspection_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('inspections.id'), nullable=False),
        sa.Column('checklist_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('checklist_type', postgresql.ENUM('repair', 'hot_work', 'work_at_height', 'gas_dangerous', 'earth_work', 'lifting', 'electrical', 'workspace', name='checklisttype', create_type=False), nullable=False),
        sa.Column('status', postgresql.ENUM('draft', 'in_progress', 'completed', 'submitted', 'archived', name='inspectionstatus', create_type=False), nullable=False, server_default='draft'),
        sa.Column('started_at', sa.DateTime(), nullable=True),
        sa.Column('completed_at', sa.DateTime(), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- inspection_item_answers ---
    op.create_table(
        'inspection_item_answers',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('inspection_checklist_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('inspection_checklists.id'), nullable=False),
        sa.Column('checklist_item_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('status', postgresql.ENUM('pass', 'fail', 'na', name='answerstatus', create_type=False), nullable=False),
        sa.Column('na_subtype', postgresql.ENUM('not_required', 'no_data', name='natype', create_type=False), nullable=True),
        sa.Column('comment', sa.Text(), nullable=True),
        sa.Column('answered_at', sa.DateTime(), nullable=True),
        sa.Column('is_offline', sa.Boolean(), nullable=False, server_default='false'),
        sa.Column('synced_at', sa.DateTime(), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- inspection_photos ---
    op.create_table(
        'inspection_photos',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('answer_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('inspection_item_answers.id'), nullable=False),
        sa.Column('file_url', sa.String(1000), nullable=False),
        sa.Column('file_size', sa.Integer(), nullable=True),
        sa.Column('mime_type', sa.String(50), nullable=True),
        sa.Column('latitude', sa.Float(), nullable=True),
        sa.Column('longitude', sa.Float(), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- inspection_assignments ---
    op.create_table(
        'inspection_assignments',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('inspection_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('inspections.id'), nullable=True, unique=True),
        sa.Column('inspector_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id'), nullable=False),
        sa.Column('enterprise_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('enterprises.id'), nullable=False),
        sa.Column('department_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('checklist_type', postgresql.ENUM('repair', 'hot_work', 'work_at_height', 'gas_dangerous', 'earth_work', 'lifting', 'electrical', 'workspace', name='checklisttype', create_type=False), nullable=False),
        sa.Column('planned_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('completed_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('status', postgresql.ENUM('draft', 'in_progress', 'completed', 'submitted', 'archived', name='inspectionstatus', create_type=False), nullable=False, server_default='draft'),
        sa.Column('month', sa.Integer(), nullable=False),
        sa.Column('year', sa.Integer(), nullable=False),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- monthly_plans ---
    op.create_table(
        'monthly_plans',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('year', sa.Integer(), nullable=False),
        sa.Column('month', sa.Integer(), nullable=False),
        sa.Column('status', postgresql.ENUM('draft', 'in_progress', 'completed', 'submitted', 'archived', name='inspectionstatus', create_type=False), nullable=False, server_default='draft'),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- monthly_plan_items ---
    op.create_table(
        'monthly_plan_items',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('plan_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('monthly_plans.id'), nullable=False),
        sa.Column('checklist_type', postgresql.ENUM('repair', 'hot_work', 'work_at_height', 'gas_dangerous', 'earth_work', 'lifting', 'electrical', 'workspace', name='checklisttype', create_type=False), nullable=False),
        sa.Column('planned_count', sa.Integer(), nullable=False),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # --- Indexes ---
    op.create_index('ix_inspection_enterprise_id', 'inspections', ['enterprise_id'])
    op.create_index('ix_inspection_status', 'inspections', ['status'])
    op.create_index('ix_inspection_assignments_inspector_id', 'inspection_assignments', ['inspector_id'])
    op.create_index('ix_inspection_assignments_enterprise_id', 'inspection_assignments', ['enterprise_id'])


def downgrade() -> None:
    op.drop_table('monthly_plan_items')
    op.drop_table('monthly_plans')
    op.drop_table('inspection_assignments')
    op.drop_table('inspection_photos')
    op.drop_table('inspection_item_answers')
    op.drop_table('inspection_checklists')
    op.drop_table('inspections')
    op.drop_table('sub_departments')
    op.drop_table('enterprises')
    op.drop_table('checklist_item_time_estimates')
    op.drop_table('checklist_item_flags')
    op.drop_table('checklist_normative_refs')
    op.drop_table('checklist_items')
    op.drop_table('checklist_sections')
    op.drop_table('checklists')
    op.drop_table('user_roles')
    op.drop_table('users')

    # Drop ENUMs
    sa.Enum(name='assignmentstatus').drop(op.get_bind())
    sa.Enum(name='natype').drop(op.get_bind())
    sa.Enum(name='answerstatus').drop(op.get_bind())
    sa.Enum(name='inspectionstatus').drop(op.get_bind())
    sa.Enum(name='checklisttype').drop(op.get_bind())
    sa.Enum(name='userrole').drop(op.get_bind())
