from pydantic import BaseModel
from typing import Optional


class PhotoUploadRequest(BaseModel):
    answer_id: str


class PhotoPresignedRequest(BaseModel):
    answer_id: str
    file_name: str
    mime_type: str
    file_size: Optional[int] = None
