from pydantic import BaseModel, Field
from typing import Optional, List, Any, Dict, Literal
from uuid import UUID
from datetime import datetime, date

from .checklist import NormativeRefOut, ItemFlagsOut, TimeEstimateOut, ChecklistDependencyOut


# === Item Answer Create (must be before AnswerSaveRequest) ===

class InspectionItemAnswerCreate(BaseModel):
    checklist_item_id: str
    status: Literal["pass", "fail", "na"]
    na_subtype: Optional[Literal["not_required", "no_data", "cannot_check"]] = None
    comment: Optional[str] = None
    # true, если ответ был сохранён на устройстве без сети (офлайн-синхронизация)
    is_offline: bool = False
    # Идемпотентный ключ локального ответа на устройстве (повторная отправка
    # той же записи не создаёт дубликат и не считается конфликтом).
    client_answer_id: Optional[str] = None
    # Время последней правки ответа на устройстве (UTC).
    client_updated_at: Optional[datetime] = None
    # Версия серверного ответа, с которой работал клиент (оптимистическая
    # блокировка). Если сервер новее — возвращается 409 с состоянием сервера.
    base_updated_at: Optional[datetime] = None
    # Клиент выбрал «оставить локальное» при разрешении конфликта.
    force: bool = False
    # Ответ проставлен автоматически по зависимости пунктов.
    is_auto: bool = False


class InspectionItemAnswerBulkCreate(BaseModel):
    inspection_checklist_id: str
    answers: List[InspectionItemAnswerCreate]


# === Item Answer Out (must be before InspectionChecklistOut) ===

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
    updated_at: Optional[datetime] = None
    client_answer_id: Optional[str] = None
    is_auto: bool = False
    photos: List[Any] = []

    model_config = {"from_attributes": True}


# === Checklist Filler Schemas ===

class ChecklistQuestionOut(BaseModel):
    item_id: UUID
    section_name: str
    section_order: int
    question: str
    order_index: int
    item_number: Optional[str] = None
    category: Optional[str] = None
    flags: Optional[ItemFlagsOut] = None
    normative_refs: List[NormativeRefOut] = []
    time_estimate: Optional[TimeEstimateOut] = None
    answer: Optional[InspectionItemAnswerOut] = None


class SectionGroupOut(BaseModel):
    section_id: UUID
    section_name: str
    order_index: int
    description: Optional[str] = None
    questions: List[ChecklistQuestionOut] = []


class ChecklistQuestionsOut(BaseModel):
    checklist_id: UUID
    checklist_type_code: str
    checklist_name: str
    sections: List[SectionGroupOut] = []
    dependencies: List[ChecklistDependencyOut] = []


class AnswerSaveRequest(BaseModel):
    inspection_checklist_id: UUID
    answers: List[InspectionItemAnswerCreate]


class AnswerSaveResponse(BaseModel):
    score: int
    violations_count: int
    answered_count: int
    total_count: int
    warnings: List[str] = []
    # Соответствие checklist_item_id -> answer_id (для прикрепления фото)
    answer_ids: Dict[str, str] = {}
    # Соответствие checklist_item_id -> updated_at ответа на сервере
    # (версия-база для оптимистической блокировки следующей правки).
    answer_updated_at: Dict[str, str] = {}


# === Photo ===

class PhotoOut(BaseModel):
    id: UUID
    answer_id: UUID
    file_url: str
    file_size: Optional[int] = None
    mime_type: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    checksum: Optional[str] = None
    updated_at: Optional[datetime] = None

    model_config = {"from_attributes": True}


# === Inspection Checklist (must be before InspectionOut) ===

class InspectionChecklistOut(BaseModel):
    id: UUID
    inspection_id: UUID
    checklist_id: Optional[UUID] = None
    checklist_type_code: str
    status: str
    started_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    answers: List[InspectionItemAnswerOut] = []
    checklist_name: Optional[str] = None

    model_config = {"from_attributes": True}


# === Inspection ===

class InspectionWorkPermitIn(BaseModel):
    checklist_type_code: str
    permit_number: Optional[str] = None
    permit_issued_at: Optional[date] = None
    is_absent: bool = False


class InspectionWorkPermitOut(BaseModel):
    id: UUID
    checklist_type_code: str
    permit_number: Optional[str] = None
    permit_issued_at: Optional[date] = None
    is_absent: bool = False

    model_config = {"from_attributes": True}


class InspectionCreate(BaseModel):
    enterprise_id: str
    department_id: Optional[str] = None
    checklist_types: List[str]
    workplace: Optional[str] = None
    # Подрядная организация, выполняющая работы (NULL — работы выполняются
    # без подрядчика).
    contractor_organization_id: Optional[str] = None
    # Наряды-допуски по видам работ, требующим их оформления.
    work_permits: List[InspectionWorkPermitIn] = []
    source: Optional[str] = "web"
    # Клиентский идемпотентный идентификатор инспекции (офлайн-создание).
    client_uuid: Optional[str] = None
    # Соответствие checklist_type_code -> клиентский UUID чек-листа.
    client_checklist_ids: Optional[Dict[str, str]] = None


class InspectionUpdate(BaseModel):
    status: Optional[str] = None
    department_id: Optional[str] = None
    workplace: Optional[str] = None
    contractor_organization_id: Optional[str] = None
    source: Optional[str] = None


class InspectionOut(BaseModel):
    id: UUID
    inspection_no: Optional[str] = None
    enterprise_id: UUID
    department_id: Optional[UUID] = None
    primary_inspector_id: UUID
    primary_inspector_name: Optional[str] = None
    checklist_types: List[str]
    status: str
    started_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    submitted_at: Optional[datetime] = None
    created_at: datetime
    score: Optional[int] = Field(default=None)
    violations_count: Optional[int] = Field(default=None)
    source: Optional[str] = None
    workplace: Optional[str] = None
    contractor_organization_id: Optional[UUID] = None
    contractor_organization_name: Optional[str] = None
    work_permits: List[InspectionWorkPermitOut] = []
    checklists: List[InspectionChecklistOut] = []

    model_config = {"from_attributes": True}


class InspectionListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: List[InspectionOut]


# === Enterprise ===

class EnterpriseCreate(BaseModel):
    name: str
    address: Optional[str] = None


class EnterpriseUpdate(BaseModel):
    name: Optional[str] = None
    address: Optional[str] = None


class EnterpriseOut(BaseModel):
    id: UUID
    name: str
    address: Optional[str] = None

    model_config = {"from_attributes": True}


# === SubDepartment ===

class SubDepartmentCreate(BaseModel):
    name: str
    # Предприятие определяется путём запроса; поле оставлено для обратной
    # совместимости со старыми клиентами.
    enterprise_id: Optional[str] = None
    parent_id: Optional[str] = None
    order_index: int = 0


class SubDepartmentUpdate(BaseModel):
    name: Optional[str] = None
    parent_id: Optional[str] = None
    order_index: Optional[int] = None


class SubDepartmentOut(BaseModel):
    id: UUID
    name: str
    enterprise_id: UUID
    parent_id: Optional[UUID] = None
    order_index: int

    model_config = {"from_attributes": True}
