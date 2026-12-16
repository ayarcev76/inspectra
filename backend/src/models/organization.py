from sqlalchemy import Column, String, Boolean, ForeignKey, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship, Mapped, mapped_column
import uuid

from .base import Base, UUIDMixin, TimestampMixin


class Organization(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "organizations"

    name: Mapped[str] = mapped_column(String(255), nullable=False)
    address: Mapped[str | None] = mapped_column(Text, nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)

    users: Mapped[list["UserRoleEntry"]] = relationship(
        "UserRoleEntry", back_populates="organization", cascade="all, delete-orphan"
    )
    enterprises: Mapped[list["Enterprise"]] = relationship(
        "Enterprise", back_populates="organization", cascade="all, delete-orphan"
    )

    model_config = {"from_attributes": True}


class ContractorOrganization(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "contractor_organizations"

    name: Mapped[str] = mapped_column(String(255), nullable=False)
    address: Mapped[str | None] = mapped_column(Text, nullable=True)
    inn: Mapped[str | None] = mapped_column(String(20), nullable=True)
    responsible_person: Mapped[str | None] = mapped_column(String(255), nullable=True)
    phone: Mapped[str | None] = mapped_column(String(50), nullable=True)
    email: Mapped[str | None] = mapped_column(String(255), nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)

    model_config = {"from_attributes": True}
