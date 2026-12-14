from sqlalchemy import Column, String, Text, Boolean, Integer
from sqlalchemy.dialects.postgresql import UUID
from uuid import uuid4

from .base import Base, TimestampMixin


class ChecklistType(Base, TimestampMixin):
    """Тип чек-листа (редактируемый через UI)."""
    __tablename__ = "checklist_types"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid4)
    code = Column(String(50), unique=True, nullable=False, index=True)  # repair, hot_work, ...
    name = Column(String(100), nullable=False)  # "Ремонтные работы"
    description = Column(Text, nullable=True)
    is_active = Column(Boolean, default=True, nullable=False)
    order_index = Column(Integer, default=0, nullable=False)
