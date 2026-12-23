"""Входящие уведомления пользователя (inbox)."""
from datetime import datetime, timezone
from types import SimpleNamespace

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.notification import UserNotification
from src.models.user import User, UserRoleEntry
from src.services.notification_service import (
    dispatch_event,
    ensure_default_settings,
    get_setting,
)


def _auth(user: User) -> dict:
    token = create_access_token({
        "sub": str(user.id),
        "roles": [],
        "pv": password_fingerprint(user.password_hash),
    })
    return {"Authorization": f"Bearer {token}"}


async def _create_user(session, email: str, role: str = "inspector") -> User:
    user = User(
        email=email,
        password_hash=hash_password("secret123"),
        full_name=email,
        is_active=True,
    )
    session.add(user)
    await session.flush()
    session.add(UserRoleEntry(user_id=user.id, role=role, scope_level="department"))
    await session.commit()
    await session.refresh(user)
    return user


async def test_inbox_api_read_flow(client, test_session):
    user = await _create_user(test_session, "inbox_user@test.com")
    other = await _create_user(test_session, "inbox_other@test.com")
    headers = _auth(user)

    n1 = UserNotification(
        user_id=user.id,
        event_key="inspection_started",
        title="Начало инспекции",
        body="Инспекция начата",
        data={"url": "/inspections/1"},
        created_at=datetime.now(timezone.utc),
    )
    n2 = UserNotification(
        user_id=user.id,
        event_key="inspection_completed",
        title="Инспекция завершена",
        body="Инспекция завершена",
        data={},
        created_at=datetime.now(timezone.utc),
    )
    other_n = UserNotification(
        user_id=other.id,
        event_key="inspection_completed",
        title="Чужое",
        body="Чужое уведомление",
        data={},
    )
    test_session.add_all([n1, n2, other_n])
    await test_session.commit()
    await test_session.refresh(n1)
    await test_session.refresh(n2)

    assert client.get("/api/v1/notifications/inbox").status_code == 401

    listing = client.get("/api/v1/notifications/inbox", headers=headers)
    assert listing.status_code == 200
    data = listing.json()
    assert data["unread_count"] == 2
    assert data["total"] == 2
    assert len(data["items"]) == 2
    assert all(item["id"] != str(other_n.id) for item in data["items"])
    types = {item["key"]: item for item in data["event_types"]}
    assert types["inspection_started"]["count"] == 1
    assert types["inspection_started"]["label"] == "Начало инспекции"
    assert types["inspection_completed"]["count"] == 1

    filtered = client.get(
        "/api/v1/notifications/inbox?event_key=inspection_completed", headers=headers
    )
    assert filtered.status_code == 200
    assert [item["id"] for item in filtered.json()["items"]] == [str(n2.id)]
    assert filtered.json()["unread_count"] == 2

    assert client.get("/api/v1/notifications/inbox/unread-count", headers=headers).json() == {
        "unread_count": 2
    }

    # Чужое уведомление отметить нельзя
    assert (
        client.post(
            f"/api/v1/notifications/inbox/{other_n.id}/read", headers=headers
        ).status_code
        == 404
    )

    read = client.post(f"/api/v1/notifications/inbox/{n1.id}/read", headers=headers)
    assert read.status_code == 200
    assert read.json()["is_read"] is True
    assert client.get("/api/v1/notifications/inbox/unread-count", headers=headers).json() == {
        "unread_count": 1
    }

    unread_listing = client.get(
        "/api/v1/notifications/inbox?unread_only=true", headers=headers
    ).json()
    assert len(unread_listing["items"]) == 1
    assert unread_listing["items"][0]["id"] == str(n2.id)

    read_all = client.post("/api/v1/notifications/inbox/read-all", headers=headers)
    assert read_all.status_code == 200
    assert read_all.json()["updated"] == 1
    assert client.get("/api/v1/notifications/inbox/unread-count", headers=headers).json() == {
        "unread_count": 0
    }

    # Удаление: чужое нельзя, своё удаляется и пропадает из списка
    assert (
        client.delete(
            f"/api/v1/notifications/inbox/{other_n.id}", headers=headers
        ).status_code
        == 404
    )
    deleted = client.delete(
        f"/api/v1/notifications/inbox/{n1.id}", headers=headers
    )
    assert deleted.status_code == 204
    after_delete = client.get("/api/v1/notifications/inbox", headers=headers).json()
    assert after_delete["total"] == 1
    assert all(item["id"] != str(n1.id) for item in after_delete["items"])
    assert client.delete(
        f"/api/v1/notifications/inbox/{n1.id}", headers=headers
    ).status_code == 404


async def test_dispatch_event_creates_inbox_rows(test_session):
    admin = await _create_user(test_session, "inbox_admin@test.com", role="admin")

    await ensure_default_settings(test_session)
    setting = await get_setting(test_session, "inspection_started")
    for existing in list(setting.recipients):
        await test_session.delete(existing)
    await test_session.flush()
    from src.models.notification import NotificationRecipient

    test_session.add(
        NotificationRecipient(
            setting_id=setting.id,
            recipient_type="role",
            role="admin",
        )
    )
    setting.email_enabled = False
    setting.push_enabled = False
    await test_session.commit()

    inspection = SimpleNamespace(
        id="11111111-1111-1111-1111-111111111111",
        inspection_no="INS-TEST-0001",
        violations_count=0,
    )
    await dispatch_event(test_session, "inspection_started", inspection=inspection)
    await test_session.commit()

    from sqlalchemy import select

    rows = (
        await test_session.execute(
            select(UserNotification).where(UserNotification.user_id == admin.id)
        )
    ).scalars().all()
    assert len(rows) == 1
    row = rows[0]
    assert row.event_key == "inspection_started"
    assert row.title == "Начало инспекции"
    assert "INS-TEST-0001" in row.body
    assert row.data["inspection_id"] == inspection.id
    assert row.is_read is False
