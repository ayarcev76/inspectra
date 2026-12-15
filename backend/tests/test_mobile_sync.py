"""Мобильные офлайн-эндпоинты: bootstrap, delta-sync, идемпотентность."""
from datetime import datetime, timezone
from types import SimpleNamespace
from uuid import UUID, uuid4

import pytest

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.checklist import Checklist
from src.models.checklist_type import ChecklistType
from src.models.inspection import (
    Enterprise,
    Inspection,
    InspectionChecklist,
    InspectionPhoto,
    SubDepartment,
)
from src.models.organization import Organization
from src.models.user import User, UserRoleEntry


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
    enterprise_id=None,
    organization_id=None,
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
            scope_level=scope_level,
        )
    )
    await session.commit()
    await session.refresh(user)
    return user


@pytest.fixture
async def env(test_session):
    org = Organization(name="Mobile Org")
    test_session.add(org)
    await test_session.flush()
    ent = Enterprise(name="Mobile Ent", organization_id=org.id)
    test_session.add(ent)
    await test_session.flush()
    dept = SubDepartment(enterprise_id=ent.id, name="Цех 1", order_index=1)
    test_session.add(dept)
    test_session.add(ChecklistType(code="workspace", name="Рабочее место"))
    await test_session.commit()

    admin = await _create_user(test_session, "mob_admin@test.com", "admin", scope_level="admin")
    inspector_a = await _create_user(
        test_session, "mob_a@test.com", "inspector", enterprise_id=ent.id
    )
    inspector_b = await _create_user(
        test_session, "mob_b@test.com", "inspector", enterprise_id=ent.id
    )
    return SimpleNamespace(
        org=org,
        ent=ent,
        dept=dept,
        admin=admin,
        inspector_a=inspector_a,
        inspector_b=inspector_b,
    )


def _create_template(client, user, name="Шаблон", type_code="workspace", extra_items=None):
    items = extra_items or [
        {
            "question": "Вопрос 1",
            "order_index": 0,
            "flags": {
                "stop_work": True,
                "gross_violation": False,
                "photo_required_yes": True,
                "photo_required_no": False,
                "allow_na": True,
            },
            "normative_refs": [
                {"normative_doc": "ПОТ", "normative_clause": "1.1", "normative_text": "Текст"}
            ],
            "time_estimate": {"estimated_seconds": 30, "weight": 1.5},
        }
    ]
    response = client.post(
        "/api/v1/checklists/",
        headers=_auth(user),
        json={
            "name": name,
            "type": type_code,
            "sections": [{"name": "Раздел 1", "order_index": 1, "items": items}],
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


def _create_inspection(client, user, ent, *, client_uuid=None, checklist_ids=None):
    payload = {
        "enterprise_id": str(ent.id),
        "checklist_types": ["workspace"],
        "workplace": "Цех",
    }
    if client_uuid:
        payload["client_uuid"] = client_uuid
    if checklist_ids:
        payload["client_checklist_ids"] = checklist_ids
    return client.post("/api/v1/inspections/", headers=_auth(user), json=payload)


def _get_questions(client, user, ins_id, ic_id):
    response = client.get(
        f"/api/v1/inspections/{ins_id}/checklists/{ic_id}/questions",
        headers=_auth(user),
    )
    assert response.status_code == 200, response.text
    return response.json()


def _save_answer(client, user, ic_id, item_id, status="pass", **extra):
    body = {"checklist_item_id": str(item_id), "status": status}
    body.update(extra)
    return client.post(
        f"/api/v1/inspections/checklists/{ic_id}/answers",
        headers=_auth(user),
        json={"inspection_checklist_id": str(ic_id), "answers": [body]},
    )


async def test_bootstrap_returns_full_dataset_for_scope(client, env):
    template = _create_template(client, env.admin)

    created = _create_inspection(client, env.admin, env.ent)
    assert created.status_code == 201, created.text
    inspection = created.json()
    ic = inspection["checklists"][0]

    q = _get_questions(client, env.admin, inspection["id"], ic["id"])
    item_id = q["sections"][0]["questions"][0]["item_id"]

    started = client.post(
        f"/api/v1/inspections/{inspection['id']}/start",
        headers=_auth(env.admin),
    )
    assert started.status_code == 200, started.text

    saved = _save_answer(client, env.admin, ic["id"], item_id, status="pass")
    assert saved.status_code == 200, saved.text
    answer_id = saved.json()["answer_ids"][item_id]

    response = client.get("/api/v1/mobile/bootstrap", headers=_auth(env.admin))
    assert response.status_code == 200, response.text
    data = response.json()

    assert data["sync_version"]
    assert data["server_time"]
    assert data["user"]["email"] == "mob_admin@test.com"
    assert any(o["id"] == str(env.org.id) for o in data["organizations"])
    assert any(e["id"] == str(env.ent.id) for e in data["enterprises"])
    assert any(d["id"] == str(env.dept.id) for d in data["departments"])
    assert any(t["code"] == "workspace" for t in data["checklist_types"])

    tmpl = next(t for t in data["templates"] if t["id"] == template["id"])
    section = tmpl["sections"][0]
    item = section["items"][0]
    assert item["question"] == "Вопрос 1"
    assert item["flags"]["stop_work"] is True
    assert item["flags"]["allow_na"] is True
    assert item["normative_refs"][0]["normative_doc"] == "ПОТ"
    assert item["time_estimate"]["estimated_seconds"] == 30

    insp = next(i for i in data["inspections"] if i["id"] == inspection["id"])
    assert insp["status"] == "in_progress"
    assert insp["updated_at"]
    assert insp["checklists"][0]["answers"][0]["id"] == answer_id
    assert insp["checklists"][0]["answers"][0]["status"] == "pass"


async def test_bootstrap_includes_photo_metadata(client, env, test_session):
    _create_template(client, env.admin)
    created = _create_inspection(client, env.admin, env.ent)
    inspection = created.json()
    ic = inspection["checklists"][0]
    q = _get_questions(client, env.admin, inspection["id"], ic["id"])
    item_id = q["sections"][0]["questions"][0]["item_id"]
    client.post(f"/api/v1/inspections/{inspection['id']}/start", headers=_auth(env.admin))
    saved = _save_answer(client, env.admin, ic["id"], item_id, status="pass")
    answer_id = UUID(saved.json()["answer_ids"][item_id])

    photo = InspectionPhoto(
        answer_id=answer_id,
        file_url="photos/test.jpg",
        file_size=123,
        mime_type="image/jpeg",
        checksum="abc",
    )
    test_session.add(photo)
    await test_session.commit()
    await test_session.refresh(photo)

    response = client.get("/api/v1/mobile/bootstrap", headers=_auth(env.admin))
    assert response.status_code == 200, response.text
    photos = response.json()["photos"]
    found = next(p for p in photos if p["id"] == str(photo.id))
    assert found["answer_id"] == str(answer_id)
    assert found["checksum"] == "abc"
    assert found["mime_type"] == "image/jpeg"
    assert found["inspection_id"] == inspection["id"]


async def test_bootstrap_rbac_inspector_sees_only_own(client, env, test_session):
    _create_template(client, env.admin)
    ins_a = _create_inspection(client, env.admin, env.ent).json()
    ins_b = Inspection(
        enterprise_id=env.ent.id,
        primary_inspector_id=env.inspector_b.id,
        inspection_no="INS-B-0001",
        checklist_types=["workspace"],
        status="draft",
        source="mobile",
    )
    test_session.add(ins_b)
    await test_session.commit()

    response = client.get("/api/v1/mobile/bootstrap", headers=_auth(env.inspector_a))
    assert response.status_code == 200, response.text
    ids = {i["id"] for i in response.json()["inspections"]}
    # Инспектор A не видит ни инспекцию администратора, ни инспекцию B.
    assert ins_a["id"] not in ids
    assert str(ins_b.id) not in ids

    admin_resp = client.get("/api/v1/mobile/bootstrap", headers=_auth(env.admin))
    admin_ids = {i["id"] for i in admin_resp.json()["inspections"]}
    assert ins_a["id"] in admin_ids
    assert str(ins_b.id) in admin_ids


async def test_delta_sync_returns_changes_and_tombstones(client, env, test_session):
    _create_template(client, env.admin)
    created = _create_inspection(client, env.admin, env.ent)
    inspection = created.json()
    ic = inspection["checklists"][0]
    q = _get_questions(client, env.admin, inspection["id"], ic["id"])
    item_id = q["sections"][0]["questions"][0]["item_id"]
    client.post(f"/api/v1/inspections/{inspection['id']}/start", headers=_auth(env.admin))
    saved = _save_answer(client, env.admin, ic["id"], item_id, status="pass")
    answer_id = saved.json()["answer_ids"][item_id]

    first = client.get("/api/v1/mobile/sync", headers=_auth(env.admin))
    assert first.status_code == 200, first.text
    since = first.json()["sync_version"]
    assert any(i["id"] == inspection["id"] for i in first.json()["inspections"])

    # Изменение ответа + удаление ответа/инспекции после since.
    updated = _save_answer(
        client, env.admin, ic["id"], item_id,
        status="fail", comment="Нарушение",
    )
    assert updated.status_code == 200, updated.text

    delta = client.get(
        "/api/v1/mobile/sync",
        params={"since": since},
        headers=_auth(env.admin),
    )
    assert delta.status_code == 200, delta.text
    delta_data = delta.json()
    assert any(i["id"] == inspection["id"] for i in delta_data["inspections"])
    answer = next(
        a
        for i in delta_data["inspections"]
        if i["id"] == inspection["id"]
        for cl in i["checklists"]
        for a in cl["answers"]
    )
    assert answer["status"] == "fail"

    deleted_resp = client.delete(
        f"/api/v1/inspections/checklists/{ic['id']}/answers/{item_id}",
        headers=_auth(env.admin),
    )
    assert deleted_resp.status_code == 204, deleted_resp.text

    second_since = delta_data["sync_version"]
    delta2 = client.get(
        "/api/v1/mobile/sync",
        params={"since": second_since},
        headers=_auth(env.admin),
    )
    assert delta2.status_code == 200, delta2.text
    deleted = delta2.json()["deleted"]
    assert any(a["id"] == answer_id for a in deleted["answers"])
    assert any(t["entity_type"] == "answer" for t in delta2.json()["tombstones"])

    delete_insp = client.delete(
        f"/api/v1/inspections/{inspection['id']}",
        headers=_auth(env.admin),
    )
    assert delete_insp.status_code == 204, delete_insp.text
    third_since = delta2.json()["sync_version"]
    delta3 = client.get(
        "/api/v1/mobile/sync",
        params={"since": third_since},
        headers=_auth(env.admin),
    )
    assert delta3.status_code == 200, delta3.text
    assert inspection["id"] in delta3.json()["deleted"]["inspections"]


async def test_delta_sync_reports_template_update_and_delete(client, env):
    template = _create_template(client, env.admin, name="Шаблон 1")
    since = client.get("/api/v1/mobile/sync", headers=_auth(env.admin)).json()["sync_version"]

    updated = client.put(
        f"/api/v1/checklists/{template['id']}",
        headers=_auth(env.admin),
        json={
            "name": "Шаблон 1 (v2)",
            "sections": [
                {
                    "name": "Раздел",
                    "order_index": 1,
                    "items": [{"question": "Новый вопрос", "order_index": 0}],
                }
            ],
        },
    )
    assert updated.status_code == 200, updated.text

    delta = client.get(
        "/api/v1/mobile/sync",
        params={"since": since},
        headers=_auth(env.admin),
    )
    assert delta.status_code == 200, delta.text
    templates = delta.json()["templates"]
    # Новая активная версия и деактивированная старая.
    assert any(t["name"] == "Шаблон 1 (v2)" and t["is_active"] for t in templates)
    assert any(t["id"] == template["id"] and not t["is_active"] for t in templates)


async def test_delta_sync_always_includes_active_templates_with_dependencies(client, env):
    created = client.post(
        "/api/v1/checklists/",
        headers=_auth(env.admin),
        json={
            "name": "Шаблон с зависимостью",
            "type": "workspace",
            "sections": [{
                "name": "Раздел",
                "order_index": 0,
                "items": [
                    {"question": "Главный", "order_index": 0, "client_item_id": "a"},
                    {"question": "Зависимый", "order_index": 1, "client_item_id": "b"},
                ],
            }],
            "dependencies": [{
                "trigger_client_item_id": "a",
                "dependent_client_item_id": "b",
                "trigger_status": "fail",
                "auto_status": "na",
                "auto_na_subtype": "no_data",
            }],
        },
    )
    assert created.status_code == 201, created.text

    since = client.get("/api/v1/mobile/sync", headers=_auth(env.admin)).json()["sync_version"]
    delta = client.get(
        "/api/v1/mobile/sync",
        params={"since": since},
        headers=_auth(env.admin),
    )
    assert delta.status_code == 200, delta.text
    templates = delta.json()["templates"]
    template = next(t for t in templates if t["name"] == "Шаблон с зависимостью")
    assert template["is_active"] is True
    assert len(template["dependencies"]) == 1
    assert template["dependencies"][0]["auto_status"] == "na"
    assert template["dependencies"][0]["auto_na_subtype"] == "no_data"


async def test_offline_create_idempotent_by_client_uuid(client, env):
    _create_template(client, env.admin)
    inspection_uuid = str(uuid4())
    checklist_uuid = str(uuid4())

    first = _create_inspection(
        client,
        env.admin,
        env.ent,
        client_uuid=inspection_uuid,
        checklist_ids={"workspace": checklist_uuid},
    )
    assert first.status_code == 201, first.text
    data = first.json()
    assert data["id"] == inspection_uuid
    assert data["client_uuid"] == inspection_uuid
    ic = next(c for c in data["checklists"] if c["checklist_type_code"] == "workspace")
    assert ic["id"] == checklist_uuid
    assert ic["client_uuid"] == checklist_uuid

    replay = _create_inspection(
        client,
        env.admin,
        env.ent,
        client_uuid=inspection_uuid,
        checklist_ids={"workspace": checklist_uuid},
    )
    assert replay.status_code == 200, replay.text
    assert replay.json()["id"] == inspection_uuid
    assert replay.json()["inspection_no"] == data["inspection_no"]

    listed = client.get("/api/v1/inspections/", headers=_auth(env.admin)).json()
    assert sum(1 for i in listed["items"] if i["id"] == inspection_uuid) == 1


async def test_start_and_complete_are_idempotent(client, env):
    _create_template(
        client,
        env.admin,
        extra_items=[{"question": "Вопрос 1", "order_index": 0}],
    )
    inspection = _create_inspection(client, env.admin, env.ent).json()
    ins_id = inspection["id"]
    ic_id = inspection["checklists"][0]["id"]
    q = _get_questions(client, env.admin, ins_id, ic_id)
    item_id = q["sections"][0]["questions"][0]["item_id"]

    start1 = client.post(f"/api/v1/inspections/{ins_id}/start", headers=_auth(env.admin))
    start2 = client.post(f"/api/v1/inspections/{ins_id}/start", headers=_auth(env.admin))
    assert start1.status_code == 200, start1.text
    assert start2.status_code == 200, start2.text
    assert start2.json()["status"] == "in_progress"

    saved = _save_answer(client, env.admin, ic_id, item_id, status="pass")
    assert saved.status_code == 200, saved.text
    complete1 = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    complete2 = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    assert complete1.status_code == 200, complete1.text
    assert complete2.status_code == 200, complete2.text
    assert complete2.json()["status"] == "completed"


async def test_sync_filter_by_inspection_id(client, env):
    _create_template(client, env.admin)
    ins1 = _create_inspection(client, env.admin, env.ent).json()
    ins2 = _create_inspection(client, env.admin, env.ent).json()
    since = client.get("/api/v1/mobile/sync", headers=_auth(env.admin)).json()["sync_version"]

    # Изменяем ответ во второй инспекции.
    client.post(f"/api/v1/inspections/{ins2['id']}/start", headers=_auth(env.admin))
    ic2 = ins2["checklists"][0]
    q = _get_questions(client, env.admin, ins2["id"], ic2["id"])
    item_id = q["sections"][0]["questions"][0]["item_id"]
    _save_answer(client, env.admin, ic2["id"], item_id, status="pass")

    filtered = client.get(
        "/api/v1/mobile/sync",
        params={"since": since, "inspection_id": ins1["id"]},
        headers=_auth(env.admin),
    )
    assert filtered.status_code == 200, filtered.text
    ids = {i["id"] for i in filtered.json()["inspections"]}
    assert ins1["id"] not in ids
    assert ins2["id"] not in ids

    unfiltered = client.get(
        "/api/v1/mobile/sync",
        params={"since": since},
        headers=_auth(env.admin),
    )
    assert ins2["id"] in {i["id"] for i in unfiltered.json()["inspections"]}
