"""Настройки уведомлений и резолвинг получателей с учётом зон видимости."""
from sqlalchemy import select

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.inspection import Enterprise, Inspection, SubDepartment
from src.models.notification import NotificationRecipient, NotificationSetting
from src.models.organization import ContractorOrganization, Organization
from src.models.user import User, UserRoleEntry
from src.services.notification_service import (
    ensure_default_settings,
    get_setting,
    resolve_event_recipients,
)


def _auth(user: User) -> dict:
    token = create_access_token({
        "sub": str(user.id),
        "roles": [],
        "pv": password_fingerprint(user.password_hash),
    })
    return {"Authorization": f"Bearer {token}"}


async def _create_user(
    session,
    email: str,
    role: str,
    *,
    organization_id=None,
    enterprise_id=None,
    department_id=None,
    contractor_organization_id=None,
    scope_level: str = "department",
) -> User:
    user = User(
        email=email,
        password_hash=hash_password("secret123"),
        full_name=email,
        is_active=True,
    )
    session.add(user)
    await session.flush()
    session.add(
        UserRoleEntry(
            user_id=user.id,
            role=role,
            organization_id=organization_id,
            enterprise_id=enterprise_id,
            department_id=department_id,
            contractor_organization_id=contractor_organization_id,
            scope_level=scope_level,
        )
    )
    await session.commit()
    await session.refresh(user)
    return user


async def test_notification_settings_admin_only(client, test_session):
    admin = await _create_user(test_session, "notif_admin@test.com", "admin", scope_level="admin")
    inspector = await _create_user(test_session, "notif_inspector@test.com", "inspector")

    response = client.get("/api/v1/notifications/settings", headers=_auth(inspector))
    assert response.status_code == 403

    response = client.get("/api/v1/notifications/settings", headers=_auth(admin))
    assert response.status_code == 200
    data = response.json()
    keys = {event["key"] for event in data["events"]}
    assert {
        "registration_request_created",
        "inspection_started",
        "inspection_completed",
        "inspection_critical_violation",
    } <= keys
    assert {role["value"] for role in data["roles"]} == {
        "admin", "inspector", "manager", "department_manager", "contractor",
    }
    assert "delivery" in data


async def test_update_notification_setting(client, test_session):
    admin = await _create_user(test_session, "notif_admin2@test.com", "admin", scope_level="admin")

    response = client.put(
        "/api/v1/notifications/settings/inspection_completed",
        headers=_auth(admin),
        json={
            "is_enabled": True,
            "email_enabled": True,
            "push_enabled": False,
            "recipients": [
                {"recipient_type": "role", "role": "manager"},
                {"recipient_type": "email", "email": "safety@example.com"},
            ],
        },
    )
    assert response.status_code == 200, response.text
    data = response.json()
    assert data["is_enabled"] is True
    assert {r["recipient_type"] for r in data["recipients"]} == {"role", "email"}
    assert any(r["email"] == "safety@example.com" for r in data["recipients"])

    response = client.put(
        "/api/v1/notifications/settings/unknown_event",
        headers=_auth(admin),
        json={"is_enabled": True, "recipients": []},
    )
    assert response.status_code == 404

    response = client.put(
        "/api/v1/notifications/settings/inspection_completed",
        headers=_auth(admin),
        json={
            "is_enabled": True,
            "recipients": [{"recipient_type": "role", "role": "unknown_role"}],
        },
    )
    assert response.status_code == 422


async def test_recipients_respect_manager_and_contractor_zones(test_session):
    org_a = Organization(name="Zone Org A")
    org_b = Organization(name="Zone Org B")
    test_session.add_all([org_a, org_b])
    await test_session.flush()

    ent_a = Enterprise(name="Zone Ent A", organization_id=org_a.id)
    ent_b = Enterprise(name="Zone Ent B", organization_id=org_b.id)
    test_session.add_all([ent_a, ent_b])
    await test_session.flush()

    dept_a1 = SubDepartment(enterprise_id=ent_a.id, name="Цех A1")
    dept_a2 = SubDepartment(enterprise_id=ent_a.id, name="Цех A2")
    test_session.add_all([dept_a1, dept_a2])
    await test_session.flush()

    contractor_a = ContractorOrganization(name="Zone Contractor A")
    contractor_b = ContractorOrganization(name="Zone Contractor B")
    test_session.add_all([contractor_a, contractor_b])
    await test_session.flush()

    manager_org_a = await _create_user(
        test_session, "mgr_org_a@test.com", "manager",
        organization_id=org_a.id, scope_level="organization",
    )
    await _create_user(
        test_session, "mgr_org_b@test.com", "manager",
        organization_id=org_b.id, scope_level="organization",
    )
    await _create_user(
        test_session, "mgr_ent_a@test.com", "manager",
        organization_id=org_a.id, enterprise_id=ent_a.id, scope_level="enterprise",
    )
    await _create_user(
        test_session, "mgr_dept_a1@test.com", "manager",
        organization_id=org_a.id, enterprise_id=ent_a.id,
        department_id=dept_a1.id, scope_level="department",
    )
    await _create_user(
        test_session, "mgr_dept_a2@test.com", "manager",
        organization_id=org_a.id, enterprise_id=ent_a.id,
        department_id=dept_a2.id, scope_level="department",
    )
    await _create_user(
        test_session, "contractor_a@test.com", "contractor",
        contractor_organization_id=contractor_a.id, scope_level="organization",
    )
    await _create_user(
        test_session, "contractor_b@test.com", "contractor",
        contractor_organization_id=contractor_b.id, scope_level="organization",
    )
    inspector = await _create_user(test_session, "inspector_zone@test.com", "inspector")
    admin = await _create_user(test_session, "admin_zone@test.com", "admin", scope_level="admin")

    inspection = Inspection(
        enterprise_id=ent_a.id,
        organization_id=org_a.id,
        department_id=dept_a1.id,
        contractor_organization_id=contractor_a.id,
        primary_inspector_id=inspector.id,
        inspection_no="INS-ZONE-0001",
        checklist_types=["workspace"],
        status="in_progress",
        source="web",
    )
    test_session.add(inspection)
    await test_session.commit()
    await test_session.refresh(inspection)

    await ensure_default_settings(test_session)

    setting = await get_setting(test_session, "inspection_completed")
    for existing in list(setting.recipients):
        await test_session.delete(existing)
    await test_session.flush()
    test_session.add(
        NotificationRecipient(setting_id=setting.id, recipient_type="role", role="manager")
    )
    await test_session.commit()
    await test_session.refresh(setting)

    recipients = await resolve_event_recipients(test_session, setting, inspection)
    emails = {r["email"] for r in recipients}
    assert emails == {
        "mgr_org_a@test.com",
        "mgr_ent_a@test.com",
        "mgr_dept_a1@test.com",
    }

    setting = await get_setting(test_session, "inspection_critical_violation")
    for existing in list(setting.recipients):
        await test_session.delete(existing)
    await test_session.flush()
    test_session.add(
        NotificationRecipient(setting_id=setting.id, recipient_type="role", role="contractor")
    )
    test_session.add(
        NotificationRecipient(setting_id=setting.id, recipient_type="role", role="admin")
    )
    await test_session.commit()
    await test_session.refresh(setting)

    recipients = await resolve_event_recipients(test_session, setting, inspection)
    emails = {r["email"] for r in recipients}
    assert emails == {"contractor_a@test.com", "admin_zone@test.com"}

    setting = await get_setting(test_session, "inspection_started")
    recipients = await resolve_event_recipients(test_session, setting, inspection)
    assert {r["email"] for r in recipients} == {
        "mgr_dept_a1@test.com",
        "contractor_a@test.com",
    }

    # Без выбранной подрядной организации подрядчик не уведомляется.
    inspection.contractor_organization_id = None
    recipients = await resolve_event_recipients(test_session, setting, inspection)
    assert {r["email"] for r in recipients} == {"mgr_dept_a1@test.com"}
