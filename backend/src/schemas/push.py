from typing import Optional

from pydantic import BaseModel


class WebPushSubscribeIn(BaseModel):
    endpoint: str
    p256dh: str
    auth: str
    user_agent: Optional[str] = None


class WebPushUnsubscribeIn(BaseModel):
    endpoint: str


class MobilePushRegisterIn(BaseModel):
    token: str
    platform: str = "android"
    device_id: Optional[str] = None


class MobilePushUnregisterIn(BaseModel):
    token: str
