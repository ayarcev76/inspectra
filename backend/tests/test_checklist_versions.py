"""Неизменяемые версии шаблонов чек-листов.

Правка шаблона создаёт новую версию, а инспекции, привязанные к старой,
продолжают показывать её вопросы. Используемую версию удалить нельзя.
"""
from types import SimpleNamespace

import pytest

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.checklist_type import ChecklistType
from src.models.inspection import Enterprise
from src.models.organization import Organization
from src.models.user import User, UserRoleEntry


def _auth(user: User) -> dict:
    token = create_access_token({
        "sub": str(user.id),
        "roles": ["admin"],
        "pv": password_fingerprint(user.password_hash),
    })
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
async def setup(test_session):
    admin = User(
        email="cl_admin@test.com",
        password_hash=hash_password("Test12345"),
        full_name="Admin",
        is_active=True,
    )
    test_session.add(admin)
    await test_session.flush()
    test_session.add(UserRoleEntry(user_id=admin.id, role="admin", scope_level="admin"))

    org = Organization(name="Org V")
    test_session.add(org)
    await test_session.flush()
    ent = Enterprise(name="Ent V", organization_id=org.id)
    test_session.add(ent)
    test_session.add(ChecklistType(code="workspace", name="Рабочее место"))
    await test_session.commit()
    return SimpleNamespace(admin=admin, ent=ent)


def _create_checklist(client, setup, question: str):
    response = client.post(
        "/api/v1/checklists/",
        headers=_auth(setup.admin),
        json={
            "name": "Шаблон V",
            "type": "workspace",
            "sections": [{
                "name": "Раздел 1",
                "order_index": 0,
                "items": [{"question": question, "order_index": 0}],
            }],
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


def _create_inspection(client, setup):
    response = client.post(
        "/api/v1/inspections/",
        headers=_auth(setup.admin),
        json={
            "enterprise_id": str(setup.ent.id),
            "checklist_types": ["workspace"],
            "workplace": "Цех",
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


def _questions(client, setup, inspection, ic_id):
    response = client.get(
        f"/api/v1/inspections/{inspection['id']}/checklists/{ic_id}/questions",
        headers=_auth(setup.admin),
    )
    assert response.status_code == 200, response.text
    return [q["question"] for s in response.json()["sections"] for q in s["questions"]]


def test_editing_template_creates_version_and_preserves_history(client, setup):
    v1 = _create_checklist(client, setup, "Старый вопрос")
    ins1 = _create_inspection(client, setup)
    ic1 = ins1["checklists"][0]
    assert ic1["checklist_id"] == v1["id"]
    assert _questions(client, setup, ins1, ic1["id"]) == ["Старый вопрос"]

    update = client.put(
        f"/api/v1/checklists/{v1['id']}",
        headers=_auth(setup.admin),
        json={
            "name": "Шаблон V",
            "type_code": "workspace",
            "sections": [{
                "name": "Раздел 1",
                "order_index": 0,
                "items": [{"question": "Новый вопрос", "order_index": 0}],
            }],
        },
    )
    assert update.status_code == 200, update.text
    v2 = update.json()
    assert v2["id"] != v1["id"]
    assert v2["version"] == 2

    # История старой инспекции не изменилась
    assert _questions(client, setup, ins1, ic1["id"]) == ["Старый вопрос"]

    # Новая инспекция фиксирует новую версию
    ins2 = _create_inspection(client, setup)
    ic2 = ins2["checklists"][0]
    assert ic2["checklist_id"] == v2["id"]
    assert _questions(client, setup, ins2, ic2["id"]) == ["Новый вопрос"]


def test_used_version_cannot_be_deleted(client, setup):
    v1 = _create_checklist(client, setup, "Вопрос")
    _create_inspection(client, setup)

    response = client.delete(f"/api/v1/checklists/{v1['id']}", headers=_auth(setup.admin))
    assert response.status_code == 409


def test_unused_version_can_be_deleted(client, setup):
    v1 = _create_checklist(client, setup, "Вопрос")

    response = client.delete(f"/api/v1/checklists/{v1['id']}", headers=_auth(setup.admin))
    assert response.status_code == 204


def test_inactive_template_can_be_activated(client, setup):
    v1 = _create_checklist(client, setup, "Вопрос v1")
    update = client.put(
        f"/api/v1/checklists/{v1['id']}",
        headers=_auth(setup.admin),
        json={
            "name": "Шаблон V",
            "type_code": "workspace",
            "sections": [{
                "name": "Раздел 1",
                "order_index": 0,
                "items": [{"question": "Вопрос v2", "order_index": 0}],
            }],
        },
    )
    assert update.status_code == 200, update.text
    v2 = update.json()
    assert v2["is_active"] is True

    # Старая версия неактивна, но её можно снова сделать активной.
    old = client.get(f"/api/v1/checklists/{v1['id']}", headers=_auth(setup.admin))
    assert old.json()["is_active"] is False
    activated = client.post(
        f"/api/v1/checklists/{v1['id']}/activate", headers=_auth(setup.admin)
    )
    assert activated.status_code == 200, activated.text
    assert activated.json()["is_active"] is True

    # Активной остаётся только выбранная версия.
    active = client.get(
        "/api/v1/checklists/?is_active=true", headers=_auth(setup.admin)
    )
    ids = {item["id"] for item in active.json()["items"]}
    assert ids == {v1["id"]}


def test_inactive_template_can_be_edited_and_made_active(client, setup):
    v1 = _create_checklist(client, setup, "Вопрос v1")
    first_edit = client.put(
        f"/api/v1/checklists/{v1['id']}",
        headers=_auth(setup.admin),
        json={
            "name": "Шаблон V",
            "type_code": "workspace",
            "sections": [{
                "name": "Раздел 1",
                "order_index": 0,
                "items": [{"question": "Вопрос v2", "order_index": 0}],
            }],
        },
    )
    assert first_edit.status_code == 200, first_edit.text
    v2 = first_edit.json()

    # Неактивную версию можно отредактировать и сразу активировать.
    second_edit = client.put(
        f"/api/v1/checklists/{v1['id']}",
        headers=_auth(setup.admin),
        json={
            "name": "Шаблон V",
            "type_code": "workspace",
            "is_active": True,
            "sections": [{
                "name": "Раздел 1",
                "order_index": 0,
                "items": [{"question": "Вопрос v3", "order_index": 0}],
            }],
        },
    )
    assert second_edit.status_code == 200, second_edit.text
    v3 = second_edit.json()
    assert v3["id"] not in {v1["id"], v2["id"]}
    assert v3["is_active"] is True
    assert v3["version"] == 3

    active = client.get(
        "/api/v1/checklists/?is_active=true", headers=_auth(setup.admin)
    )
    active_ids = {item["id"] for item in active.json()["items"]}
    assert active_ids == {v3["id"]}


def test_list_returns_inactive_templates_by_default(client, setup):
    v1 = _create_checklist(client, setup, "Вопрос")
    update = client.put(
        f"/api/v1/checklists/{v1['id']}",
        headers=_auth(setup.admin),
        json={
            "name": "Неактивный шаблон",
            "type_code": "workspace",
            "is_active": False,
            "sections": [{
                "name": "Раздел 1",
                "order_index": 0,
                "items": [{"question": "Вопрос", "order_index": 0}],
            }],
        },
    )
    assert update.status_code == 200, update.text
    inactive = update.json()
    assert inactive["is_active"] is False

    # Без параметра is_active возвращаются все шаблоны, включая неактивные.
    listed = client.get("/api/v1/checklists/", headers=_auth(setup.admin))
    assert listed.status_code == 200, listed.text
    ids = {item["id"] for item in listed.json()["items"]}
    assert v1["id"] in ids
    assert inactive["id"] in ids

    # Явный фильтр продолжает работать.
    active_only = client.get(
        "/api/v1/checklists/?is_active=true", headers=_auth(setup.admin)
    )
    assert active_only.status_code == 200, active_only.text
    assert active_only.json()["items"] == []
