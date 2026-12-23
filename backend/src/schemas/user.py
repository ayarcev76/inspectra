from pydantic import BaseModel, EmailStr, Field
from typing import Optional, List
from datetime import datetime
from uuid import UUID


class UserBase(BaseModel):
    email: str
    full_name: str
    manager_email: Optional[str] = None


class UserCreate(UserBase):
    password: str
    roles: Optional[List[dict]] = None  # List of {role, enterprise_id, organization_id, scope_level}


class UserUpdate(BaseModel):
    full_name: Optional[str] = None
    email: Optional[str] = None
    manager_email: Optional[str] = None
    is_active: Optional[bool] = None
    roles: Optional[List[dict]] = None  # List of {role, enterprise_id, organization_id, scope_level}


class UserRoleOut(BaseModel):
    id: UUID
    user_id: UUID
    enterprise_id: Optional[UUID] = None
    organization_id: Optional[UUID] = None
    department_id: Optional[UUID] = None
    contractor_organization_id: Optional[UUID] = None
    scope_level: str = "admin"
    role: str
    created_at: datetime

    model_config = {"from_attributes": True}


class UserOut(BaseModel):
    id: UUID
    email: str
    full_name: str
    manager_email: Optional[str] = None
    is_active: bool
    last_login: Optional[datetime] = None
    created_at: datetime
    roles: List[str] = []
    user_roles: List[UserRoleOut] = []

    model_config = {"from_attributes": True}


class UserRoleCreate(BaseModel):
    enterprise_id: Optional[str] = None
    organization_id: Optional[str] = None
    department_id: Optional[str] = None
    contractor_organization_id: Optional[str] = None
    scope_level: str = "admin"
    role: str


class UserListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: List[UserOut]
