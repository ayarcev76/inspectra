import uuid

from sqlalchemy import String, Text, Boolean, ForeignKey, DateTime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from .base import Base, UUIDMixin, TimestampMixin


class BiometricDevice(Base, UUIDMixin, TimestampMixin):
    """Зарегистрированное устройство для биометрического входа.

    Приватный ключ никогда не покидает устройство; сервер хранит публичный
    ECDSA P-256 ключ (base64 DER SPKI) и одноразовый challenge с TTL.
    """

    __tablename__ = "biometric_devices"

    device_id: Mapped[str] = mapped_column(
        String(128), unique=True, index=True, nullable=False
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    device_type: Mapped[str] = mapped_column(
        String(32), nullable=False, default="android"
    )
    public_key: Mapped[str] = mapped_column(Text, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    last_login_at: Mapped[DateTime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    challenge: Mapped[str | None] = mapped_column(String(255), nullable=True)
    challenge_expires_at: Mapped[DateTime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
