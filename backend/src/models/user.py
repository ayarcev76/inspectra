from datetime import datetime
from sqlalchemy import Column, String, Boolean, ForeignKey, DateTime, UniqueConstraint as SACheck, ForeignKeyConstraint
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship, Mapped, mapped_column
import uuid

from .base import Base, UUIDMixin, TimestampMixin, pg_enum
from ..core.constants import UserRole, UserScopeLevel

class User(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "users"
    
    email: Mapped[str] = mapped_column(String(255), unique=True, nullable=False, index=True)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    full_name: Mapped[str] = mapped_column(String(255), nullable=False)
    manager_email: Mapped[str | None] = mapped_column(String(255), nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    last_login: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    
    user_roles: Mapped[list["UserRoleEntry"]] = relationship(
        "UserRoleEntry", back_populates="user", cascade="all, delete-orphan"
    )

class UserRoleEntry(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "user_roles"
    
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    enterprise_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    organization_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("organizations.id"), nullable=True)
    department_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("sub_departments.id"), nullable=True)
    contractor_organization_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("contractor_organizations.id"), nullable=True
    )
    scope_level: Mapped[str] = mapped_column(pg_enum(UserScopeLevel), default=UserScopeLevel.ADMIN, nullable=False)
    role: Mapped[str] = mapped_column(pg_enum(UserRole), nullable=False)
    
    user: Mapped["User"] = relationship("User", back_populates="user_roles")
    organization: Mapped["Organization | None"] = relationship(
        "Organization",
        back_populates="users",
    )
    
    __table_args__ = (
        SACheck("user_id", "role", "enterprise_id", name="uq_user_role_enterprise"),
    )
