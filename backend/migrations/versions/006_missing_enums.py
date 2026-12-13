"""Create missing enum types: UserScopeLevel, OrganizationType

Revision ID: 006_missing_enums
Revises: 005_fix_type_code
Create Date: 2026-12-07

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '006_missing_enums'
down_revision = '005_fix_type_code'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Create UserScopeLevel enum (used by user_roles.scope_level)
    op.execute("""
        DO $$ BEGIN
            CREATE TYPE "UserScopeLevel" AS ENUM ('admin', 'enterprise', 'organization');
        EXCEPTION WHEN duplicate_object THEN null;
        END $$;
    """)

    # Create OrganizationType enum
    op.execute("""
        DO $$ BEGIN
            CREATE TYPE "OrganizationType" AS ENUM ('enterprise', 'organization');
        EXCEPTION WHEN duplicate_object THEN null;
        END $$;
    """)


def downgrade() -> None:
    op.execute("DROP TYPE IF EXISTS \"OrganizationType\"")
    op.execute("DROP TYPE IF EXISTS \"UserScopeLevel\"")
