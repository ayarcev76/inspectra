"""Add department_id to user_roles for department-level scope.

Allows assigning a user's visibility scope down to a specific
sub-department (подразделение), not just organization/enterprise.

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '012_user_role_department'
down_revision = '011_drop_planning'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        'user_roles',
        sa.Column(
            'department_id',
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey('sub_departments.id'),
            nullable=True,
        ),
    )


def downgrade() -> None:
    op.drop_constraint('user_roles_department_id_fkey', 'user_roles', type_='foreignkey')
    op.drop_column('user_roles', 'department_id')
