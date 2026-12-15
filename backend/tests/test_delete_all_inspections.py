"""Массовое удаление инспекций: только администратор с уровнем «Все»."""
from types import SimpleNamespace

import pytest

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.checklist_type import ChecklistType
from src.models.inspection import Enterprise, Inspection
from src.models.organization import Organization
from src.models.user import User, UserRoleEntry


def _auth(user: User) -> dict:
    token = create_access_token({
        "sub": str(user.id),
        "roles": [],
        "pv": password_fingerprint(user.password_hash),
    })
    return {"Authorization": f"Bearer {token}"}


async def _create_user(session, email: str, role: str, scope_level: str) -> User:
    user = User(
        email=email,
        password_hash=hash_password("Test12345"),
        full_name=email,
        is_active=True,
    )
    session.add(user)
    await session.flush()
    session.add(UserRoleEntry(user_id=user.id, role=role, scope_level=scope_level))
    await session.commit()
    await session.refresh(user)
    return user


@pytest.fixture
async def env(test_session):
    full_admin = await _create_user(test_session, "delall_admin@test.com", "admin", "admin")
    limited_admin = await _create_user(test_session, "delall_limited@test.com", "admin", "department")
    inspector = await _create_user(test_session, "delall_inspector@test.com", "inspector", "department")

    org = Organization(name="Delete All Org")
    test_session.add(org)
    await test_session.flush()
    ent = Enterprise(name="Delete All Ent", organization_id=org.id)
    test_session.add(ent)
    test_session.add(ChecklistType(code="workspace", name="Рабочее место"))
    await test_session.flush()

    for idx in range(2):
        test_session.add(Inspection(
            enterprise_id=ent.id,
            primary_inspector_id=inspector.id,
            inspection_no=f"INS-DEL-{idx:04d}",
            checklist_types=["workspace"],
            status="draft",
            source="web",
        ))
    await test_session.commit()
    return SimpleNamespace(
        full_admin=full_admin,
        limited_admin=limited_admin,
        inspector=inspector,
    )


def test_delete_all_requires_admin_with_full_scope(client, env):
    for user in (env.inspector, env.limited_admin):
        response = client.delete(
            "/api/v1/inspections/all", headers=_auth(user)
        )
        assert response.status_code == 403, response.text

    # Инспекции не затронуты неуспешными попытками.
    listed = client.get("/api/v1/inspections/", headers=_auth(env.full_admin))
    assert listed.status_code == 200
    assert listed.json()["total"] == 2


def test_delete_all_succeeds_for_full_admin(client, env):
    response = client.delete(
        "/api/v1/inspections/all", headers=_auth(env.full_admin)
    )
    assert response.status_code == 200, response.text
    assert response.json()["deleted"] == 2

    listed = client.get("/api/v1/inspections/", headers=_auth(env.full_admin))
    assert listed.status_code == 200
    assert listed.json()["total"] == 0
    assert listed.json()["items"] == []
