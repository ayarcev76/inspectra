from typing import List, Literal, Optional
from uuid import UUID

from pydantic import BaseModel, Field


class NotificationRecipientIn(BaseModel):
    recipient_type: Literal["role", "user", "email"]
    role: Optional[str] = None
    user_id: Optional[UUID] = None
    email: Optional[str] = None


class NotificationSettingUpdate(BaseModel):
    is_enabled: bool = True
    email_enabled: bool = True
    push_enabled: bool = False
    recipients: List[NotificationRecipientIn] = Field(default_factory=list)
