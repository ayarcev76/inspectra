"""Add 'department' value to UserScopeLevel enum.

The DB enum was created with only admin/organization/enterprise,
but the model (and UI) also supports department-level scope.

"""
from alembic import op

# revision identifiers, used by Alembic.
revision = '013_department_scope_enum'
down_revision = '012_user_role_department'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # ALTER TYPE ... ADD VALUE must not be used in the same transaction it is
    # added in, so run it in an autocommit block.
    with op.get_context().autocommit_block():
        op.execute("ALTER TYPE \"UserScopeLevel\" ADD VALUE IF NOT EXISTS 'department'")


def downgrade() -> None:
    # PostgreSQL does not support removing a value from an enum type.
    pass
