"""Матрица доступа: инспектор не видит чужие инспекции, роли берутся из БД."""
from datetime import datetime
from types import SimpleNamespace

import pytest

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.checklist_type import ChecklistType
from src.models.inspection import Enterprise, Inspection, InspectionChecklist, SubDepartment
from src.models.organization import ContractorOrganization, Organization
from src.models.user import User, UserRoleEntry


def _auth(user: User) -> dict:
    """Токен без roles в claims — проверки должны читать роли из БД."""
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
    enterprise_id=None,
    organization_id=None,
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
            enterprise_id=enterprise_id,
            organization_id=organization_id,
            department_id=department_id,
            contractor_organization_id=contractor_organization_id,
            scope_level=scope_level,
        )
    )
    await session.commit()
    await session.refresh(user)
    return user


@pytest.fixture
async def world(test_session):
    org_a = Organization(name="Org A")
    org_b = Organization(name="Org B")
    test_session.add_all([org_a, org_b])
    await test_session.flush()

    ent_a = Enterprise(name="Ent A", organization_id=org_a.id)
    ent_b = Enterprise(name="Ent B", organization_id=org_b.id)
    test_session.add_all([ent_a, ent_b])
    await test_session.flush()

    inspector_a = await _create_user(
        test_session, "inspector_a@test.com", "inspector", enterprise_id=ent_a.id
    )
    inspector_b = await _create_user(
        test_session, "inspector_b@test.com", "inspector", enterprise_id=ent_b.id
    )
    manager_a = await _create_user(
        test_session, "manager_a@test.com", "manager",
        enterprise_id=ent_a.id, scope_level="enterprise",
    )
    manager_empty = await _create_user(
        test_session, "manager_empty@test.com", "manager", scope_level="department"
    )
    contractor_org_a = ContractorOrganization(name="Подрядчик А")
    test_session.add(contractor_org_a)
    await test_session.flush()
    contractor = await _create_user(
        test_session, "contractor@test.com", "contractor",
        contractor_organization_id=contractor_org_a.id,
        scope_level="organization",
    )
    admin = await _create_user(test_session, "admin@test.com", "admin", scope_level="admin")
    fake_admin = await _create_user(
        test_session, "fake_admin@test.com", "inspector", scope_level="admin"
    )

    ins_a = Inspection(
        enterprise_id=ent_a.id,
        contractor_organization_id=contractor_org_a.id,
        primary_inspector_id=inspector_a.id,
        inspection_no="INS-A-0001",
        checklist_types=["workspace"],
        status="draft",
        source="web",
        started_at=datetime(2026, 12, 8),
    )
    ins_b = Inspection(
        enterprise_id=ent_b.id,
        primary_inspector_id=inspector_b.id,
        inspection_no="INS-B-0001",
        checklist_types=["workspace"],
        status="draft",
        source="web",
        started_at=datetime(2026, 12, 8),
    )
    test_session.add_all([ins_a, ins_b])
    await test_session.commit()
    await test_session.refresh(ins_a)
    await test_session.refresh(ins_b)

    test_session.add(ChecklistType(code="workspace", name="Рабочее место"))
    await test_session.flush()
    ic_b = InspectionChecklist(
        inspection_id=ins_b.id,
        checklist_type_code="workspace",
        status="draft",
    )
    test_session.add(ic_b)
    await test_session.commit()
    await test_session.refresh(ic_b)

    return SimpleNamespace(
        org_a=org_a, org_b=org_b, ent_a=ent_a, ent_b=ent_b,
        inspector_a=inspector_a, inspector_b=inspector_b,
        manager_a=manager_a, manager_empty=manager_empty,
        contractor=contractor, contractor_org_a=contractor_org_a,
        admin=admin, fake_admin=fake_admin,
        ins_a=ins_a, ins_b=ins_b, ic_b=ic_b,
    )


def test_inspector_cannot_read_foreign_inspection(client, world):
    response = client.get(f"/api/v1/inspections/{world.ins_b.id}", headers=_auth(world.inspector_a))
    assert response.status_code == 403


def test_inspector_reads_own_inspection(client, world):
    response = client.get(f"/api/v1/inspections/{world.ins_a.id}", headers=_auth(world.inspector_a))
    assert response.status_code == 200


def test_inspector_list_contains_only_own(client, world):
    response = client.get("/api/v1/inspections/", headers=_auth(world.inspector_a))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()["items"]}
    assert str(world.ins_a.id) in ids
    assert str(world.ins_b.id) not in ids


def test_admin_sees_all_inspections(client, world):
    response = client.get("/api/v1/inspections/", headers=_auth(world.admin))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()["items"]}
    assert {str(world.ins_a.id), str(world.ins_b.id)} <= ids


def test_manager_sees_only_own_enterprise(client, world):
    response = client.get("/api/v1/inspections/", headers=_auth(world.manager_a))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()["items"]}
    assert str(world.ins_a.id) in ids
    assert str(world.ins_b.id) not in ids


def test_manager_cannot_read_foreign_inspection(client, world):
    response = client.get(f"/api/v1/inspections/{world.ins_b.id}", headers=_auth(world.manager_a))
    assert response.status_code == 403


def test_contractor_sees_only_own_contractor_inspections(client, world):
    response = client.get("/api/v1/inspections/", headers=_auth(world.contractor))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()["items"]}
    assert str(world.ins_a.id) in ids
    assert str(world.ins_b.id) not in ids


def test_contractor_cannot_read_foreign_inspection(client, world):
    response = client.get(f"/api/v1/inspections/{world.ins_b.id}", headers=_auth(world.contractor))
    assert response.status_code == 403


def test_contractor_cannot_write(client, world):
    response = client.patch(
        f"/api/v1/inspections/{world.ins_a.id}",
        headers=_auth(world.contractor),
        json={"workplace": "contractor-write"},
    )
    assert response.status_code == 403


def test_manager_without_scope_sees_no_inspections(client, world):
    response = client.get("/api/v1/inspections/", headers=_auth(world.manager_empty))
    assert response.status_code == 200
    assert response.json()["items"] == []


def test_inspector_cannot_change_status_of_foreign_inspection(client, world):
    response = client.post(
        f"/api/v1/inspections/{world.ins_b.id}/start",
        headers=_auth(world.inspector_a),
    )
    assert response.status_code == 403


def test_inspector_cannot_patch_foreign_inspection(client, world):
    response = client.patch(
        f"/api/v1/inspections/{world.ins_b.id}",
        headers=_auth(world.inspector_a),
        json={"workplace": "hacked"},
    )
    assert response.status_code == 403


def test_manager_cannot_write(client, world):
    response = client.patch(
        f"/api/v1/inspections/{world.ins_a.id}",
        headers=_auth(world.manager_a),
        json={"workplace": "manager-write"},
    )
    assert response.status_code == 403


def test_inspector_cannot_delete_foreign_inspection(client, world):
    response = client.delete(
        f"/api/v1/inspections/{world.ins_b.id}",
        headers=_auth(world.inspector_a),
    )
    assert response.status_code == 403


def test_inspector_cannot_list_users(client, world):
    response = client.get("/api/v1/users/", headers=_auth(world.inspector_a))
    assert response.status_code == 403


def test_scope_level_admin_does_not_grant_admin_rights(client, world):
    response = client.get("/api/v1/users/", headers=_auth(world.fake_admin))
    assert response.status_code == 403


def test_inspector_cannot_read_questions_of_foreign_inspection(client, world):
    response = client.get(
        f"/api/v1/inspections/{world.ins_b.id}/checklists/{world.ic_b.id}/questions",
        headers=_auth(world.inspector_a),
    )
    assert response.status_code == 403


def test_inspector_cannot_create_checklist(client, world):
    response = client.post(
        "/api/v1/checklists/",
        headers=_auth(world.inspector_a),
        json={"name": "Hacked", "type_code": "workspace"},
    )
    assert response.status_code == 403


def test_inspector_cannot_delete_checklist_type(client, world):
    response = client.delete(
        "/api/v1/checklist-types/00000000-0000-0000-0000-000000000000",
        headers=_auth(world.inspector_a),
    )
    assert response.status_code == 403


def test_manager_cannot_create_checklist_type(client, world):
    response = client.post(
        "/api/v1/checklist-types/",
        headers=_auth(world.manager_a),
        json={"code": "new_type", "name": "New"},
    )
    assert response.status_code == 403


def test_enterprise_list_is_scoped(client, world):
    response = client.get("/api/v1/organizations/enterprises", headers=_auth(world.inspector_a))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()}
    assert str(world.ent_a.id) in ids
    assert str(world.ent_b.id) not in ids


def test_enterprises_alias_is_scoped(client, world):
    response = client.get("/api/v1/enterprises/", headers=_auth(world.inspector_a))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()}
    assert str(world.ent_b.id) not in ids


def test_admin_sees_all_enterprises(client, world):
    response = client.get("/api/v1/organizations/enterprises", headers=_auth(world.admin))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()}
    assert {str(world.ent_a.id), str(world.ent_b.id)} <= ids


def test_cannot_list_enterprises_of_foreign_org(client, world):
    response = client.get(
        f"/api/v1/organizations/{world.org_b.id}/enterprises",
        headers=_auth(world.inspector_a),
    )
    assert response.status_code == 403


def test_cannot_list_departments_of_foreign_enterprise(client, world):
    response = client.get(
        f"/api/v1/organizations/enterprises/{world.ent_b.id}/departments",
        headers=_auth(world.inspector_a),
    )
    assert response.status_code == 403


def test_weekly_report_is_scoped(client, world):
    response = client.get("/api/v1/reports/weekly/2026-12-07", headers=_auth(world.inspector_a))
    assert response.status_code == 200
    assert response.json()["total_inspections"] == 1


def test_weekly_report_admin_sees_all(client, world):
    response = client.get("/api/v1/reports/weekly/2026-12-07", headers=_auth(world.admin))
    assert response.status_code == 200
    assert response.json()["total_inspections"] == 2


def test_inspector_cannot_read_foreign_inspector_report(client, world):
    response = client.get(
        f"/api/v1/reports/monthly/inspector/{world.inspector_b.id}",
        headers=_auth(world.inspector_a),
    )
    assert response.status_code == 403


def test_dashboard_aggregates_are_global_but_recent_is_scoped(client, world):
    response = client.get("/api/v1/reports/dashboard/summary", headers=_auth(world.inspector_a))
    assert response.status_code == 200
    data = response.json()

    # Агрегаты видит любой авторизованный пользователь
    assert sum(data["inspections_by_status"].values()) == 2

    # Проваливание вглубь — только в свои инспекции
    recent_ids = {item["id"] for item in data["recent_inspections"]}
    assert str(world.ins_a.id) in recent_ids
    assert str(world.ins_b.id) not in recent_ids


def test_inspector_sees_own_organization(client, world):
    response = client.get("/api/v1/organizations/", headers=_auth(world.inspector_a))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()}
    assert ids == {str(world.org_a.id)}


def test_inspector_tree_contains_own_organization(client, world):
    response = client.get("/api/v1/organizations/tree", headers=_auth(world.inspector_a))
    assert response.status_code == 200
    ids = {item["id"] for item in response.json()}
    assert ids == {str(world.org_a.id)}


def test_inspector_cannot_read_foreign_organization(client, world):
    response = client.get(
        f"/api/v1/organizations/{world.org_b.id}",
        headers=_auth(world.inspector_a),
    )
    assert response.status_code == 403


def test_inspector_cannot_create_organization(client, world):
    response = client.post(
        "/api/v1/organizations/",
        headers=_auth(world.inspector_a),
        json={"name": "Hack"},
    )
    assert response.status_code == 403


def test_dashboard_aggregates_include_totals(client, world):
    response = client.get("/api/v1/reports/dashboard/summary", headers=_auth(world.inspector_a))
    assert response.status_code == 200
    data = response.json()
    assert data["total_inspections"] == 2
    assert "violations_count" in data
    assert "avg_score" in data


def test_dashboard_summary_filters_by_enterprise(client, world):
    response = client.get(
        f"/api/v1/reports/dashboard/summary?enterprise_id={world.ent_a.id}",
        headers=_auth(world.admin),
    )
    assert response.status_code == 200, response.text
    data = response.json()
    assert data["total_inspections"] == 1
    assert sum(data["inspections_by_status"].values()) == 1
    recent_ids = {item["id"] for item in data["recent_inspections"]}
    assert str(world.ins_a.id) in recent_ids
    assert str(world.ins_b.id) not in recent_ids


def test_dashboard_summary_filters_by_date(client, world):
    response = client.get(
        "/api/v1/reports/dashboard/summary?date_from=2000-01-01&date_to=2000-01-02",
        headers=_auth(world.admin),
    )
    assert response.status_code == 200, response.text
    data = response.json()
    assert data["total_inspections"] == 0
    assert data["recent_inspections"] == []


def test_dashboard_summary_rejects_inverted_dates(client, world):
    response = client.get(
        "/api/v1/reports/dashboard/summary?date_from=2026-12-22&date_to=2026-12-01",
        headers=_auth(world.admin),
    )
    assert response.status_code == 422


async def test_department_scope_limits_filters(client, world, test_session):
    dept_a1 = SubDepartment(
        enterprise_id=world.ent_a.id, name="Цех 1", order_index=0
    )
    dept_a2 = SubDepartment(
        enterprise_id=world.ent_a.id, name="Цех 2", order_index=1
    )
    test_session.add_all([dept_a1, dept_a2])
    await test_session.commit()
    await test_session.refresh(dept_a1)
    await test_session.refresh(dept_a2)
    dept_child = SubDepartment(
        enterprise_id=world.ent_a.id,
        parent_id=dept_a1.id,
        name="Участок 1",
        order_index=0,
    )
    test_session.add(dept_child)
    await test_session.commit()
    await test_session.refresh(dept_child)

    dept_user = await _create_user(
        test_session,
        "dept_user@test.com",
        "inspector",
        enterprise_id=world.ent_a.id,
        department_id=dept_a1.id,
        scope_level="department",
    )

    enterprises = client.get("/api/v1/enterprises/", headers=_auth(dept_user))
    assert enterprises.status_code == 200
    assert {item["id"] for item in enterprises.json()} == {str(world.ent_a.id)}

    departments = client.get(
        f"/api/v1/organizations/enterprises/{world.ent_a.id}/departments",
        headers=_auth(dept_user),
    )
    assert departments.status_code == 200, departments.text
    ids = {item["id"] for item in departments.json()}
    assert ids == {str(dept_a1.id), str(dept_child.id)}
    assert str(dept_a2.id) not in ids

    allowed = client.get(
        f"/api/v1/reports/dashboard/summary?department_id={dept_a1.id}",
        headers=_auth(dept_user),
    )
    assert allowed.status_code == 200, allowed.text

    foreign_dept = client.get(
        f"/api/v1/reports/dashboard/summary?department_id={dept_a2.id}",
        headers=_auth(dept_user),
    )
    assert foreign_dept.status_code == 403

    foreign_ent = client.get(
        f"/api/v1/reports/dashboard/summary?enterprise_id={world.ent_b.id}",
        headers=_auth(dept_user),
    )
    assert foreign_ent.status_code == 403


def test_admin_can_delete_empty_organization(client, world):
    created = client.post(
        "/api/v1/organizations/",
        headers=_auth(world.admin),
        json={"name": "Temp Org"},
    )
    assert created.status_code == 201
    org_id = created.json()["id"]

    deleted = client.delete(f"/api/v1/organizations/{org_id}", headers=_auth(world.admin))
    assert deleted.status_code == 204

    fetched = client.get(f"/api/v1/organizations/{org_id}", headers=_auth(world.admin))
    assert fetched.status_code == 404


def test_cannot_delete_organization_with_enterprises(client, world):
    response = client.delete(f"/api/v1/organizations/{world.org_a.id}", headers=_auth(world.admin))
    assert response.status_code == 409
    assert "предприят" in response.json()["error"]["message"]


async def test_cannot_delete_organization_with_checklists(client, world, test_session):
    from src.models.checklist import Checklist

    created = client.post(
        "/api/v1/organizations/",
        headers=_auth(world.admin),
        json={"name": "Org With Checklist"},
    )
    assert created.status_code == 201
    org_id = created.json()["id"]

    test_session.add(
        Checklist(
            name="Tmp checklist",
            type_code="workspace",
            version=1,
            is_active=True,
            organization_id=org_id,
        )
    )
    await test_session.commit()

    response = client.delete(f"/api/v1/organizations/{org_id}", headers=_auth(world.admin))
    assert response.status_code == 409
    assert "чек-лист" in response.json()["error"]["message"]


def test_inspector_cannot_delete_organization(client, world):
    response = client.delete(f"/api/v1/organizations/{world.org_a.id}", headers=_auth(world.inspector_a))
    assert response.status_code == 403


def test_admin_creates_department_without_enterprise_id_in_body(client, world):
    response = client.post(
        f"/api/v1/organizations/enterprises/{world.ent_a.id}/departments",
        headers=_auth(world.admin),
        json={"name": "Цех серной кислоты"},
    )
    assert response.status_code == 201
    data = response.json()
    assert data["name"] == "Цех серной кислоты"
    assert data["enterprise_id"] == str(world.ent_a.id)


def test_manager_cannot_create_department_in_own_enterprise(client, world):
    response = client.post(
        f"/api/v1/organizations/enterprises/{world.ent_a.id}/departments",
        headers=_auth(world.manager_a),
        json={"name": "Цех руководителя"},
    )
    assert response.status_code == 403


def test_manager_cannot_create_department_in_foreign_enterprise(client, world):
    response = client.post(
        f"/api/v1/organizations/enterprises/{world.ent_b.id}/departments",
        headers=_auth(world.manager_a),
        json={"name": "Чужой цех"},
    )
    assert response.status_code == 403


def test_inspector_cannot_create_department(client, world):
    response = client.post(
        f"/api/v1/organizations/enterprises/{world.ent_a.id}/departments",
        headers=_auth(world.inspector_a),
        json={"name": "Нельзя"},
    )
    assert response.status_code == 403
