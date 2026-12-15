"""Biometric devices: public key and one-time challenge storage.

Биометрические устройства хранятся в БД с публичным ключом ECDSA P-256;
challenge одноразовый с временем жизни. In-memory BiometricStore удалён.

Revision: 020_biometric_devices
Down revision: 019_answer_client_id
"""
from alembic import op

revision = '020_biometric_devices'
down_revision = '019_answer_client_id'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        CREATE TABLE IF NOT EXISTS biometric_devices (
            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
            device_id VARCHAR(128) NOT NULL UNIQUE,
            user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            device_type VARCHAR(32) NOT NULL DEFAULT 'android',
            public_key TEXT NOT NULL,
            is_active BOOLEAN NOT NULL DEFAULT TRUE,
            last_login_at TIMESTAMPTZ,
            challenge VARCHAR(255),
            challenge_expires_at TIMESTAMPTZ,
            created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
            updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
        )
        """
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_biometric_devices_user_id "
        "ON biometric_devices (user_id)"
    )


def downgrade() -> None:
    op.execute("DROP TABLE IF EXISTS biometric_devices")
