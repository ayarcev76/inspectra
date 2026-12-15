from sqlalchemy import Column, String, Text, Boolean, Integer, Float, ForeignKey, UniqueConstraint
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship, Mapped, mapped_column
import uuid

from .base import Base, UUIDMixin, TimestampMixin

from .organization import Organization  # noqa: F401
from .checklist_type import ChecklistType  # noqa: F401


class GlobalSafetyRule(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "global_safety_rules"

    name: Mapped[str] = mapped_column(String(255), nullable=False)
    code: Mapped[str] = mapped_column(String(100), nullable=False, unique=True)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    order_index: Mapped[int] = mapped_column(Integer, default=0)


class Checklist(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "checklists"

    name: Mapped[str] = mapped_column(String(255), nullable=False)
    type_code: Mapped[str] = mapped_column(String(50), ForeignKey("checklist_types.code"), nullable=False, index=True)
    version: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    enterprise_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    organization_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("organizations.id"), nullable=True)
    
    organization: Mapped["Organization | None"] = relationship("Organization")
    checklist_type: Mapped[ChecklistType | None] = relationship(ChecklistType)

    sections: Mapped[list["ChecklistSection"]] = relationship(
        "ChecklistSection", back_populates="checklist", cascade="all, delete-orphan"
    )


class ChecklistSection(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "checklist_sections"

    checklist_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("checklists.id"), nullable=False)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    order_index: Mapped[int] = mapped_column(Integer, nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)

    checklist: Mapped["Checklist"] = relationship("Checklist", back_populates="sections")
    items: Mapped[list["ChecklistItem"]] = relationship(
        "ChecklistItem", back_populates="section", cascade="all, delete-orphan", order_by="ChecklistItem.order_index"
    )


class ChecklistItem(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "checklist_items"

    section_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("checklist_sections.id"), nullable=False)
    question: Mapped[str] = mapped_column(Text, nullable=False)
    order_index: Mapped[int] = mapped_column(Integer, nullable=False)
    category: Mapped[str | None] = mapped_column(String(100), nullable=True)

    section: Mapped["ChecklistSection"] = relationship("ChecklistSection", back_populates="items")
    normative_refs: Mapped[list["ChecklistNormativeRef"]] = relationship(
        "ChecklistNormativeRef", back_populates="item", cascade="all, delete-orphan"
    )
    flags: Mapped["ChecklistItemFlags | None"] = relationship(
        "ChecklistItemFlags", back_populates="item", uselist=False, cascade="all, delete-orphan"
    )
    time_estimate: Mapped["ChecklistItemTimeEstimate | None"] = relationship(
        "ChecklistItemTimeEstimate", back_populates="item", uselist=False, cascade="all, delete-orphan"
    )


class ChecklistNormativeRef(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "checklist_normative_refs"

    item_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("checklist_items.id"), nullable=False)
    normative_doc: Mapped[str] = mapped_column(String(200), nullable=False)
    normative_clause: Mapped[str] = mapped_column(String(50), nullable=False)
    normative_text: Mapped[str | None] = mapped_column(Text, nullable=True)

    item: Mapped["ChecklistItem"] = relationship("ChecklistItem", back_populates="normative_refs")


class ChecklistItemFlags(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "checklist_item_flags"

    item_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("checklist_items.id"), nullable=False, unique=True)
    stop_work: Mapped[bool] = mapped_column(Boolean, default=False)
    gross_violation: Mapped[bool] = mapped_column(Boolean, default=False)
    safety_rule_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("global_safety_rules.id"), nullable=True)
    photo_required_yes: Mapped[bool] = mapped_column(Boolean, default=False)
    photo_required_no: Mapped[bool] = mapped_column(Boolean, default=False)
    allow_na: Mapped[bool] = mapped_column(Boolean, default=False)

    item: Mapped["ChecklistItem"] = relationship("ChecklistItem", back_populates="flags")


class ChecklistItemTimeEstimate(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "checklist_item_time_estimates"

    item_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("checklist_items.id"), nullable=False, unique=True)
    estimated_seconds: Mapped[int] = mapped_column(Integer, default=15)
    weight: Mapped[float] = mapped_column(Float, default=1.0)

    item: Mapped["ChecklistItem"] = relationship("ChecklistItem", back_populates="time_estimate")


class ChecklistItemDependency(Base, UUIDMixin, TimestampMixin):
    """Зависимость пункта шаблона от ответа на другой пункт.

    При ответе `trigger_status` на `trigger_item_id` зависимому пункту
    `dependent_item_id` автоматически выставляется `auto_status`
    (и `auto_na_subtype` для ответа «Не применимо»).
    """
    __tablename__ = "checklist_item_dependencies"
    __table_args__ = (
        UniqueConstraint(
            "trigger_item_id",
            "dependent_item_id",
            "trigger_status",
            name="uq_checklist_item_dependencies_pair",
        ),
    )

    checklist_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("checklists.id", ondelete="CASCADE"), nullable=False, index=True
    )
    trigger_item_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("checklist_items.id", ondelete="CASCADE"), nullable=False, index=True
    )
    dependent_item_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("checklist_items.id", ondelete="CASCADE"), nullable=False, index=True
    )
    trigger_status: Mapped[str] = mapped_column(String(20), nullable=False, default="fail")
    auto_status: Mapped[str] = mapped_column(String(20), nullable=False)
    auto_na_subtype: Mapped[str | None] = mapped_column(String(20), nullable=True)
