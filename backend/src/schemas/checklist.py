from pydantic import BaseModel, Field
from typing import Optional, List, Any
from uuid import UUID
from datetime import datetime


# === Out Schemas (must be first for forward refs) ===

class NormativeRefOut(BaseModel):
    id: UUID
    item_id: UUID
    normative_doc: str
    normative_clause: str
    normative_text: Optional[str] = None

    model_config = {"from_attributes": True}


class ItemFlagsOut(BaseModel):
    id: UUID
    item_id: UUID
    stop_work: bool
    gross_violation: bool
    safety_rule: Optional[str] = None
    photo_required: bool

    model_config = {"from_attributes": True}


class TimeEstimateOut(BaseModel):
    id: UUID
    item_id: UUID
    estimated_seconds: int
    weight: float

    model_config = {"from_attributes": True}


class ChecklistSectionOut(BaseModel):
    id: UUID
    checklist_id: UUID
    name: str
    order_index: int
    description: Optional[str] = None

    model_config = {"from_attributes": True}


class ChecklistItemOut(BaseModel):
    id: UUID
    section_id: UUID
    question: str
    order_index: int
    category: Optional[str] = None
    normative_refs: List[Any] = []
    flags: Optional[Any] = None
    time_estimate: Optional[Any] = None

    model_config = {"from_attributes": True}


class ChecklistOut(BaseModel):
    id: UUID
    name: str
    type: str
    version: int
    is_active: bool
    enterprise_id: Optional[UUID] = None
    created_at: datetime
    sections: List[Any] = []

    model_config = {"from_attributes": True}


# === Create Schemas ===

class NormativeRefCreate(BaseModel):
    normative_doc: str
    normative_clause: str
    normative_text: Optional[str] = None


class ItemFlagsCreate(BaseModel):
    stop_work: bool = False
    gross_violation: bool = False
    safety_rule: Optional[str] = None
    photo_required: bool = False


class TimeEstimateCreate(BaseModel):
    estimated_seconds: int = 15
    weight: float = 1.0


class ChecklistItemCreate(BaseModel):
    question: str
    order_index: int
    category: Optional[str] = None
    normative_refs: Optional[List[NormativeRefCreate]] = []
    flags: Optional[ItemFlagsCreate] = None
    time_estimate: Optional[TimeEstimateCreate] = None


class ChecklistSectionCreate(BaseModel):
    name: str
    order_index: int
    description: Optional[str] = None


# === CRUD Schemas ===

class ChecklistCreate(BaseModel):
    name: str
    type: str
    enterprise_id: Optional[str] = None


class ChecklistUpdate(BaseModel):
    name: Optional[str] = None
    type: Optional[str] = None
    version: Optional[int] = None
    is_active: Optional[bool] = None


class ChecklistListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: List[Any]
