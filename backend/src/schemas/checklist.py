from pydantic import BaseModel, Field
from typing import Optional, List, Literal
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
    safety_rule_id: Optional[UUID] = None
    safety_rule: Optional["GlobalSafetyRuleOut"] = None
    photo_required_yes: bool
    photo_required_no: bool
    allow_na: bool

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
    items: List["ChecklistItemOut"] = []

    model_config = {"from_attributes": True}


class ChecklistItemOut(BaseModel):
    id: UUID
    section_id: UUID
    question: str
    order_index: int
    category: Optional[str] = None
    normative_refs: List[NormativeRefOut] = []
    flags: Optional[ItemFlagsOut] = None
    time_estimate: Optional[TimeEstimateOut] = None

    model_config = {"from_attributes": True}


class ChecklistDependencyOut(BaseModel):
    id: UUID
    checklist_id: Optional[UUID] = None
    trigger_item_id: UUID
    dependent_item_id: UUID
    trigger_status: str
    auto_status: str
    auto_na_subtype: Optional[str] = None

    model_config = {"from_attributes": True}


class ChecklistDependencyCreate(BaseModel):
    trigger_client_item_id: str
    dependent_client_item_id: str
    trigger_status: Literal[
        "pass",
        "fail",
        "na",
        "na:not_required",
        "na:no_data",
        "na:cannot_check",
    ] = "fail"
    auto_status: Literal["pass", "fail", "na"]
    auto_na_subtype: Optional[Literal["not_required", "no_data", "cannot_check"]] = None


class ChecklistOut(BaseModel):
    id: UUID
    name: str
    type: str
    version: int
    is_active: bool
    enterprise_id: Optional[UUID] = None
    created_at: datetime
    sections: List[ChecklistSectionOut] = []
    dependencies: List[ChecklistDependencyOut] = []

    model_config = {"from_attributes": True}


class GlobalSafetyRuleOut(BaseModel):
    id: UUID
    name: str
    code: str
    description: Optional[str] = None
    is_active: bool
    order_index: int

    model_config = {"from_attributes": True}


# === Create Schemas ===

class NormativeRefCreate(BaseModel):
    normative_doc: str
    normative_clause: str
    normative_text: Optional[str] = None


class ItemFlagsCreate(BaseModel):
    stop_work: bool = False
    gross_violation: bool = False
    safety_rule_id: Optional[UUID] = None
    photo_required_yes: bool = False
    photo_required_no: bool = False
    allow_na: bool = False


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
    # Клиентская ссылка для описания зависимостей внутри сохраняемого шаблона.
    client_item_id: Optional[str] = None


class ChecklistSectionCreate(BaseModel):
    name: str
    order_index: int
    description: Optional[str] = None
    items: Optional[List[ChecklistItemCreate]] = []


class ChecklistCreate(BaseModel):
    name: str
    type: str
    enterprise_id: Optional[str] = None
    sections: Optional[List[ChecklistSectionCreate]] = []
    dependencies: Optional[List[ChecklistDependencyCreate]] = []


class ChecklistUpdate(BaseModel):
    name: Optional[str] = None
    type: Optional[str] = None
    version: Optional[int] = None
    is_active: Optional[bool] = None


# === Update Full Schemas (for nested update endpoint) ===

class ChecklistItemUpdateData(BaseModel):
    question: Optional[str] = None
    order_index: Optional[int] = None
    category: Optional[str] = None
    normative_refs: Optional[List["NormativeRefCreate"]] = []
    flags: Optional["ItemFlagsCreate"] = None
    time_estimate: Optional["TimeEstimateCreate"] = None
    client_item_id: Optional[str] = None


class ChecklistSectionUpdateData(BaseModel):
    name: str
    order_index: int = 0
    description: Optional[str] = None
    items: List[ChecklistItemUpdateData] = []


class ChecklistUpdateFull(BaseModel):
    name: Optional[str] = None
    type_code: Optional[str] = None
    is_active: Optional[bool] = None
    enterprise_id: Optional[str] = None
    sections: Optional[List[ChecklistSectionUpdateData]] = []
    dependencies: Optional[List[ChecklistDependencyCreate]] = []


class ChecklistListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: List[ChecklistOut]


class GlobalSafetyRuleCreate(BaseModel):
    name: str
    code: str
    description: Optional[str] = None
    is_active: bool = True
    order_index: int = 0


class GlobalSafetyRuleUpdate(BaseModel):
    name: Optional[str] = None
    code: Optional[str] = None
    description: Optional[str] = None
    is_active: Optional[bool] = None
    order_index: Optional[int] = None


class GlobalSafetyRuleListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: List[GlobalSafetyRuleOut]
