from pydantic import BaseModel
from typing import Optional
from uuid import UUID


class PhotoUploadRequest(BaseModel):
    answer_id: str


class PhotoPresignedRequest(BaseModel):
    file_name: str
    mime_type: str
    file_size: Optional[int] = None
