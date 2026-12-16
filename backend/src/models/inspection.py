from sqlalchemy import Column, String, DateTime, Date, Boolean, Text, ForeignKey, ARRAY, Integer, Float, UniqueConstraint
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship, Mapped, mapped_column
import uuid
from datetime import date

from .base import Base, UUIDMixin, TimestampMixin, pg_enum
from ..core.constants import InspectionStatus, AnswerStatus, NAType, InspectionSource

from .organization import Organization, ContractorOrganization  # noqa: F401
from .checklist_type import ChecklistType as ChecklistTypeModel  # noqa: F401

class Inspection(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspections"

    enterprise_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    organization_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    department_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    contractor_organization_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("contractor_organizations.id"), nullable=True
    )
    primary_inspector_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    secondary_inspector_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    work_order_no: Mapped[str | None] = mapped_column(String(100), nullable=True)
    inspection_no: Mapped[str] = mapped_column(String(20), nullable=False, unique=True)
    checklist_types: Mapped[list[str]] = mapped_column(ARRAY(String), nullable=False)
    status: Mapped[str] = mapped_column(pg_enum(InspectionStatus), default=InspectionStatus.DRAFT)
    started_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    completed_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    submitted_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    score: Mapped[int | None] = mapped_column(Integer, nullable=True)
    violations_count: Mapped[int | None] = mapped_column(Integer, default=0)
    source: Mapped[str | None] = mapped_column(pg_enum(InspectionSource), nullable=True)
    workplace: Mapped[str | None] = mapped_column(Text, nullable=True)
    client_uuid: Mapped[str | None] = mapped_column(String(255), nullable=True, unique=True, index=True)

    checklists: Mapped[list["InspectionChecklist"]] = relationship(
        "InspectionChecklist", back_populates="inspection", cascade="all, delete-orphan"
    )
    work_permits: Mapped[list["InspectionWorkPermit"]] = relationship(
        "InspectionWorkPermit",
        back_populates="inspection",
        cascade="all, delete-orphan",
        lazy="selectin",
    )

    model_config = {"from_attributes": True}


class InspectionWorkPermit(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspection_work_permits"
    __table_args__ = (
        UniqueConstraint(
            "inspection_id",
            "checklist_type_code",
            name="uq_inspection_work_permits_inspection_type",
        ),
    )

    inspection_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("inspections.id", ondelete="CASCADE"), nullable=False
    )
    checklist_type_code: Mapped[str] = mapped_column(String(50), nullable=False)
    permit_number: Mapped[str | None] = mapped_column(String(255), nullable=True)
    permit_issued_at: Mapped[date | None] = mapped_column(Date, nullable=True)
    is_absent: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    inspection: Mapped["Inspection"] = relationship(
        "Inspection", back_populates="work_permits"
    )

    model_config = {"from_attributes": True}

class InspectionChecklist(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspection_checklists"
    
    inspection_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("inspections.id"), nullable=False)
    checklist_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    checklist_type_code: Mapped[str] = mapped_column(String(50), ForeignKey("checklist_types.code"), nullable=False, index=True)
    status: Mapped[str] = mapped_column(pg_enum(InspectionStatus), default=InspectionStatus.DRAFT)
    started_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    completed_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    client_uuid: Mapped[str | None] = mapped_column(String(255), nullable=True, unique=True, index=True)
    
    inspection: Mapped["Inspection"] = relationship("Inspection", back_populates="checklists")
    answers: Mapped[list["InspectionItemAnswer"]] = relationship(
        "InspectionItemAnswer", back_populates="inspection_checklist", cascade="all, delete-orphan"
    )

class InspectionItemAnswer(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspection_item_answers"
    __table_args__ = (
        UniqueConstraint(
            "inspection_checklist_id",
            "client_answer_id",
            name="uq_inspection_item_answers_ic_client_answer",
        ),
    )
    
    inspection_checklist_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("inspection_checklists.id"), nullable=False)
    checklist_item_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), nullable=False)
    status: Mapped[str] = mapped_column(pg_enum(AnswerStatus), nullable=False)
    na_subtype: Mapped[str | None] = mapped_column(pg_enum(NAType), nullable=True)
    comment: Mapped[str | None] = mapped_column(Text, nullable=True)
    answered_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    is_offline: Mapped[bool] = mapped_column(Boolean, default=False)
    synced_at: Mapped[DateTime | None] = mapped_column(DateTime, nullable=True)
    client_answer_id: Mapped[str | None] = mapped_column(String(255), nullable=True)
    is_auto: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    
    inspection_checklist: Mapped["InspectionChecklist"] = relationship(
        "InspectionChecklist", back_populates="answers"
    )
    photos: Mapped[list["InspectionPhoto"]] = relationship(
        "InspectionPhoto", back_populates="answer", cascade="all, delete-orphan"
    )

class InspectionPhoto(Base, UUIDMixin, TimestampMixin):
    __tablename__ = "inspection_photos"
    __table_args__ = (
        UniqueConstraint("answer_id", "checksum", name="uq_inspection_photos_answer_checksum"),
    )

    answer_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("inspection_item_answers.id"), nullable=False)
    file_url: Mapped[str] = mapped_column(String(1000), nullable=False)
    file_size: Mapped[int] = mapped_column(Integer, nullable=True)
    mime_type: Mapped[str] = mapped_column(String(50), nullable=True)
    latitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    longitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    checksum: Mapped[str | None] = mapped_column(String(64), nullable=True)
    
    answer: Mapped["InspectionItemAnswer"] = relationship("InspectionItemAnswer", back_populates="photos")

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
