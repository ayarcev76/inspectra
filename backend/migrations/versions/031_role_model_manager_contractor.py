"""Новая ролевая модель: admin, inspector, manager, contractor.

Роли coordinator и scheduler объединяются в manager (руководитель).
Для роли contractor добавляется привязка к подрядной организации
(user_roles.contractor_organization_id). Неадминистративный scope у
преобразованных ролей сбрасывается на department, если он был admin.

Revision: 031_role_model_manager_contractor
Down revision: 030_remove_submitted_status
"""
from alembic import op

revision = '031_role_model_manager_contractor'
down_revision = '030_remove_submitted_status'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        ALTER TABLE user_roles
        ADD COLUMN IF NOT EXISTS contractor_organization_id UUID
        REFERENCES contractor_organizations(id)
        """
    )

    op.execute('ALTER TYPE "UserRole" RENAME TO "UserRole_old"')
    op.execute(
        """
        CREATE TYPE "UserRole" AS ENUM (
            'admin', 'inspector', 'manager', 'contractor'
        )
        """
    )
    op.execute(
        """
        ALTER TABLE user_roles
        ALTER COLUMN role TYPE "UserRole"
        USING (
            CASE role::text
                WHEN 'coordinator' THEN 'manager'
                WHEN 'scheduler' THEN 'manager'
                ELSE role::text
            END
        )::"UserRole"
        """
    )
    op.execute('DROP TYPE "UserRole_old"')

    # Административный scope допустим только у роли admin.
    op.execute(
        """
        UPDATE user_roles
        SET scope_level = 'department'
        WHERE role <> 'admin' AND scope_level = 'admin'
        """
    )


def downgrade() -> None:
    op.execute('ALTER TYPE "UserRole" RENAME TO "UserRole_old"')
    op.execute(
        """
        CREATE TYPE "UserRole" AS ENUM (
            'admin', 'inspector', 'coordinator', 'scheduler'
        )
        """
    )
    op.execute(
        """
        ALTER TABLE user_roles
        ALTER COLUMN role TYPE "UserRole"
        USING (
            CASE role::text
                WHEN 'manager' THEN 'coordinator'
                WHEN 'contractor' THEN 'inspector'
                ELSE role::text
            END
        )::"UserRole"
        """
    )
    op.execute('DROP TYPE "UserRole_old"')
    op.execute('ALTER TABLE user_roles DROP COLUMN IF EXISTS contractor_organization_id')
