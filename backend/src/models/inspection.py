from sqlalchemy import Column, String, DateTime, Boolean, Text, ForeignKey, ARRAY, Integer, Float
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship, Mapped, mapped_column
import uuid

from .base import Base, UUIDMixin, TimestampMixin, pg_enum
from ..core.constants import InspectionStatus, AnswerStatus, NAType, InspectionSource

from .organization import Organization  # noqa: F401
from .checklist_type import ChecklistType as ChecklistTypeModel  # noqa: F401

class Inspection(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspections"

    enterprise_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    organization_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    department_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    primary_inspector_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    secondary_inspector_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    work_order_no: Mapped[str | None] = mapped_column(String(100), nullable=True)
    checklist_types: Mapped[list[str]] = mapped_column(ARRAY(String), nullable=False)
    status: Mapped[str] = mapped_column(pg_enum(InspectionStatus), default=InspectionStatus.DRAFT)
    started_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    completed_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    submitted_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    score: Mapped[int | None] = mapped_column(Integer, nullable=True)
    violations_count: Mapped[int | None] = mapped_column(Integer, default=0)
    source: Mapped[str | None] = mapped_column(pg_enum(InspectionSource), nullable=True)

    checklists: Mapped[list["InspectionChecklist"]] = relationship(
        "InspectionChecklist", back_populates="inspection", cascade="all, delete-orphan"
    )
    assignment: Mapped["InspectionAssignment | None"] = relationship(
        "InspectionAssignment", back_populates="inspection", uselist=False
    )

    model_config = {"from_attributes": True}

class InspectionChecklist(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspection_checklists"
    
    inspection_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("inspections.id"), nullable=False)
    checklist_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    checklist_type_code: Mapped[str] = mapped_column(String(50), ForeignKey("checklist_types.code"), nullable=False, index=True)
    status: Mapped[str] = mapped_column(pg_enum(InspectionStatus), default=InspectionStatus.DRAFT)
    started_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    completed_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    
    inspection: Mapped["Inspection"] = relationship("Inspection", back_populates="checklists")
    answers: Mapped[list["InspectionItemAnswer"]] = relationship(
        "InspectionItemAnswer", back_populates="inspection_checklist", cascade="all, delete-orphan"
    )

class InspectionItemAnswer(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspection_item_answers"
    
    inspection_checklist_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("inspection_checklists.id"), nullable=False)
    checklist_item_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    status: Mapped[str] = mapped_column(pg_enum(AnswerStatus), nullable=False)
    na_subtype: Mapped[str | None] = mapped_column(pg_enum(NAType), nullable=True)
    comment: Mapped[str | None] = mapped_column(Text, nullable=True)
    answered_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    is_offline: Mapped[bool] = mapped_column(Boolean, default=False)
    synced_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    
    inspection_checklist: Mapped["InspectionChecklist"] = relationship(
        "InspectionChecklist", back_populates="answers"
    )
    photos: Mapped[list["InspectionPhoto"]] = relationship(
        "InspectionPhoto", back_populates="answer", cascade="all, delete-orphan"
    )

class InspectionPhoto(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspection_photos"
    
    answer_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("inspection_item_answers.id"), nullable=False)
    file_url: Mapped[str] = mapped_column(String(1000), nullable=False)
    file_size: Mapped[int] = mapped_column(Integer, nullable=True)
    mime_type: Mapped[str] = mapped_column(String(50), nullable=True)
    latitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    longitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    
    answer: Mapped["InspectionItemAnswer"] = relationship("InspectionItemAnswer", back_populates="photos")

class InspectionAssignment(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspection_assignments"
    
    inspection_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("inspections.id"), nullable=True, unique=True)
    inspector_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    enterprise_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    department_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    checklist_type_code: Mapped[str] = mapped_column(String(50), ForeignKey("checklist_types.code"), nullable=False, index=True)
    planned_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    completed_count: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(pg_enum(InspectionStatus), default=InspectionStatus.DRAFT)
    month: Mapped[int] = mapped_column(Integer, nullable=False)
    year: Mapped[int] = mapped_column(Integer, nullable=False)
    
    inspection: Mapped["Inspection | None"] = relationship("Inspection", back_populates="assignment", uselist=False)

class MonthlyPlan(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "monthly_plans"
    
    year: Mapped[int] = mapped_column(Integer, nullable=False)
    month: Mapped[int] = mapped_column(Integer, nullable=False)
    status: Mapped[str] = mapped_column(pg_enum(InspectionStatus), default=InspectionStatus.DRAFT)
    
    items: Mapped[list["MonthlyPlanItem"]] = relationship(
        "MonthlyPlanItem", back_populates="plan", cascade="all, delete-orphan"
    )

class MonthlyPlanItem(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "monthly_plan_items"
    
    plan_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("monthly_plans.id"), nullable=False)
    checklist_type_code: Mapped[str] = mapped_column(String(50), ForeignKey("checklist_types.code"), nullable=False, index=True)
    planned_count: Mapped[int] = mapped_column(Integer, nullable=False)
    
    plan: Mapped["MonthlyPlan"] = relationship("MonthlyPlan", back_populates="items")

class Enterprise(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "enterprises"
    
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    address: Mapped[str | None] = mapped_column(Text, nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    coordinator_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    organization_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("organizations.id"), nullable=True)
    
    organization: Mapped["Organization | None"] = relationship("Organization", back_populates="enterprises")

class SubDepartment(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "sub_departments"
    
    enterprise_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("enterprises.id"), nullable=False)
    parent_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("sub_departments.id"), nullable=True)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    order_index: Mapped[int] = mapped_column(Integer, default=0)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
