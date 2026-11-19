from pydantic import BaseModel
from typing import Generic, TypeVar

T = TypeVar("T")

class PaginatedResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: list[T]
