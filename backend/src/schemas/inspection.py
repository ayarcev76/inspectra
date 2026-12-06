from pydantic import BaseModel, Field
from typing import Optional, List, Any
from uuid import UUID
from datetime import datetime


# === Inspection ===

class InspectionCreate(BaseModel):
    enterprise_id: str
    department_id: Optional[str] = None
    primary_inspector_id: str
    secondary_inspector_id: Optional[str] = None
    work_order_no: Optional[str] = None
    checklist_types: List[str]
    source: Optional[str] = "web"


class InspectionUpdate(BaseModel):
    status: Optional[str] = None
    department_id: Optional[str] = None
    secondary_inspector_id: Optional[str] = None


class InspectionOut(BaseModel):
    id: UUID
    enterprise_id: UUID
    department_id: Optional[UUID] = None
    primary_inspector_id: UUID
    secondary_inspector_id: Optional[UUID] = None
    work_order_no: Optional[str] = None
    checklist_types: List[str]
    status: str
    started_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    submitted_at: Optional[datetime] = None
    created_at: datetime
    score: Optional[int] = Field(default=None)
    violations_count: Optional[int] = Field(default=None)
    source: Optional[str] = None

    model_config = {"from_attributes": True}


class InspectionListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: List[InspectionOut]


# === Inspection Checklist ===

class InspectionChecklistOut(BaseModel):
    id: UUID
    inspection_id: UUID
    checklist_id: UUID
    checklist_type_code: str
    status: str
    started_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    answers: List[Any] = []

    model_config = {"from_attributes": True}


# === Item Answer ===

class InspectionItemAnswerCreate(BaseModel):
    checklist_item_id: str
    status: str  # pass, fail, na
    na_subtype: Optional[str] = None  # not_required, no_data
    comment: Optional[str] = None


class InspectionItemAnswerBulkCreate(BaseModel):
    inspection_checklist_id: str
    answers: List[InspectionItemAnswerCreate]


class InspectionItemAnswerOut(BaseModel):
    id: UUID
    inspection_checklist_id: UUID
    checklist_item_id: UUID
    status: str
    na_subtype: Optional[str] = None
    comment: Optional[str] = None
    answered_at: Optional[datetime] = None
    is_offline: bool
    synced_at: Optional[datetime] = None
    photos: List[Any] = []

    model_config = {"from_attributes": True}


# === Photo ===

class PhotoOut(BaseModel):
    id: UUID
    answer_id: UUID
    file_url: str
    file_size: Optional[int] = None
    mime_type: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None

    model_config = {"from_attributes": True}


# === Assignment ===

class InspectionAssignmentCreate(BaseModel):
    inspector_id: str
    enterprise_id: str
    department_id: Optional[str] = None
    checklist_type: str
    planned_count: int = Field(gt=0)
    month: int
    year: int

    model_config = {"populate_by_name": True}


class InspectionAssignmentUpdate(BaseModel):
    planned_count: Optional[int] = None
    completed_count: Optional[int] = None
    status: Optional[str] = None


class InspectionAssignmentOut(BaseModel):
    id: UUID
    inspection_id: Optional[UUID] = None
    inspector_id: UUID
    enterprise_id: UUID
    department_id: Optional[UUID] = None
    checklist_type_code: str
    planned_count: int
    completed_count: int
    status: str
    month: int
    year: int
    created_at: datetime

    model_config = {"from_attributes": True}


class AssignmentListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: List[Any]


# === Monthly Plan ===

class MonthlyPlanItemCreate(BaseModel):
    checklist_type: str
    planned_count: int = Field(gt=0)


class MonthlyPlanCreate(BaseModel):
    year: int
    month: int
    items: List[MonthlyPlanItemCreate]


class MonthlyPlanItemOut(BaseModel):
    id: UUID
    plan_id: UUID
    checklist_type_code: str
    planned_count: int

    model_config = {"from_attributes": True}


class MonthlyPlanOut(BaseModel):
    id: UUID
    year: int
    month: int
    status: str
    created_at: datetime
    items: List[Any] = []

    model_config = {"from_attributes": True}


# === Enterprise ===

class EnterpriseCreate(BaseModel):
    name: str
    address: Optional[str] = None
    organization_id: Optional[str] = None


class EnterpriseUpdate(BaseModel):
    name: Optional[str] = None
    address: Optional[str] = None
    is_active: Optional[bool] = None
    coordinator_id: Optional[str] = None
    organization_id: Optional[str] = None


class EnterpriseOut(BaseModel):
    id: UUID
    name: str
    address: Optional[str] = None
    is_active: bool
    organization_id: Optional[UUID] = None
    created_at: datetime

    model_config = {"from_attributes": True}


# === SubDepartment ===

class SubDepartmentCreate(BaseModel):
    enterprise_id: str
    parent_id: Optional[str] = None
    name: str
    order_index: int = 0


class SubDepartmentUpdate(BaseModel):
    name: Optional[str] = None
    order_index: Optional[int] = None
    is_active: Optional[bool] = None


class SubDepartmentOut(BaseModel):
    id: UUID
    enterprise_id: UUID
    parent_id: Optional[UUID] = None
    name: str
    order_index: int
    is_active: bool

    model_config = {"from_attributes": True}
