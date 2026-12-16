from pydantic import BaseModel
from typing import Optional, List
from uuid import UUID
from datetime import datetime


class OrganizationCreate(BaseModel):
    name: str
    address: Optional[str] = None


class OrganizationUpdate(BaseModel):
    name: Optional[str] = None
    address: Optional[str] = None
    is_active: Optional[bool] = None


class OrganizationOut(BaseModel):
    id: UUID
    name: str
    address: Optional[str] = None
    is_active: bool
    created_at: datetime

    model_config = {"from_attributes": True}


class OrganizationTreeItem(BaseModel):
    id: UUID
    name: str
    address: Optional[str] = None
    is_active: bool
    enterprises: List["EnterpriseTreeItem"] = []

    model_config = {"from_attributes": True}


class EnterpriseTreeItem(BaseModel):
    id: UUID
    name: str
    address: Optional[str] = None
    is_active: bool
    departments: List["DepartmentTreeItem"] = []

    model_config = {"from_attributes": True}


class DepartmentTreeItem(BaseModel):
    id: UUID
    name: str
    parent_id: Optional[UUID] = None
    is_active: bool
    children: List["DepartmentTreeItem"] = []

    model_config = {"from_attributes": True}


OrganizationTreeItem.model_rebuild()
EnterpriseTreeItem.model_rebuild()
DepartmentTreeItem.model_rebuild()


# === Contractor organizations ===

class ContractorOrganizationCreate(BaseModel):
    name: str
    address: Optional[str] = None
    inn: Optional[str] = None
    responsible_person: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None


class ContractorOrganizationUpdate(BaseModel):
    name: Optional[str] = None
    address: Optional[str] = None
    inn: Optional[str] = None
    responsible_person: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    is_active: Optional[bool] = None


class ContractorOrganizationOut(BaseModel):
    id: UUID
    name: str
    address: Optional[str] = None
    inn: Optional[str] = None
    responsible_person: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    is_active: bool
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None

    model_config = {"from_attributes": True}
