from pydantic import BaseModel, ConfigDict
from typing import Optional
from uuid import UUID
from datetime import datetime


class ChecklistTypeBase(BaseModel):
    code: str
    name: str
    description: Optional[str] = None
    is_active: bool = True
    order_index: int = 0


class ChecklistTypeCreate(ChecklistTypeBase):
    pass


class ChecklistTypeUpdate(BaseModel):
    code: Optional[str] = None
    name: Optional[str] = None
    description: Optional[str] = None
    is_active: Optional[bool] = None
    order_index: Optional[int] = None


class ChecklistTypeOut(ChecklistTypeBase):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    created_at: datetime
    updated_at: datetime


class ChecklistTypeListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: list[ChecklistTypeOut]
