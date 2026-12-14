"""Правила сохранения ответов и завершения инспекции (Phase 6)."""
from types import SimpleNamespace

import pytest

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.checklist import ChecklistItemFlags
from src.models.checklist_type import ChecklistType
from src.models.inspection import Enterprise, InspectionItemAnswer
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
async def env(test_session):
    admin = User(
        email="rules_admin@test.com",
        password_hash=hash_password("Test12345"),
        full_name="Admin",
        is_active=True,
    )
    test_session.add(admin)
    await test_session.flush()
    test_session.add(UserRoleEntry(user_id=admin.id, role="admin", scope_level="admin"))

    org = Organization(name="Rules Org")
    test_session.add(org)
    await test_session.flush()
    ent = Enterprise(name="Rules Ent", organization_id=org.id)
    test_session.add(ent)
    test_session.add(ChecklistType(code="workspace", name="Рабочее место"))
    await test_session.commit()
    return SimpleNamespace(admin=admin, ent=ent)


def _setup_inspection(client, env, items):
    checklist = client.post(
        "/api/v1/checklists/",
        headers=_auth(env.admin),
        json={
            "name": "Шаблон правил",
            "type": "workspace",
            "sections": [{"name": "Раздел", "order_index": 0, "items": items}],
        },
    )
    assert checklist.status_code == 201, checklist.text

    inspection = client.post(
        "/api/v1/inspections/",
        headers=_auth(env.admin),
        json={
            "enterprise_id": str(env.ent.id),
            "checklist_types": ["workspace"],
            "workplace": "Цех",
        },
    )
    assert inspection.status_code == 201, inspection.text
    ins = inspection.json()
    ic = ins["checklists"][0]

    questions = client.get(
        f"/api/v1/inspections/{ins['id']}/checklists/{ic['id']}/questions",
        headers=_auth(env.admin),
    )
    assert questions.status_code == 200, questions.text
    q = questions.json()["sections"][0]["questions"]

    started = client.post(f"/api/v1/inspections/{ins['id']}/start", headers=_auth(env.admin))
    assert started.status_code == 200, started.text
    return ins["id"], ic["id"], q


def _save(client, env, ic_id, answers):
    return client.post(
        f"/api/v1/inspections/checklists/{ic_id}/answers",
        headers=_auth(env.admin),
        json={"inspection_checklist_id": str(ic_id), "answers": answers},
    )


def test_fail_requires_comment(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env, [{"question": "Вопрос 1", "order_index": 0}]
    )
    response = _save(client, env, ic_id, [
        {"checklist_item_id": str(q[0]["item_id"]), "status": "fail"}
    ])
    assert response.status_code == 422
    assert "комментар" in response.json()["error"]["message"]


def test_na_requires_subtype_and_pass_forbids_it(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env, [{"question": "Вопрос 1", "order_index": 0}]
    )
    no_subtype = _save(client, env, ic_id, [
        {"checklist_item_id": str(q[0]["item_id"]), "status": "na"}
    ])
    assert no_subtype.status_code == 422

    pass_with_subtype = _save(client, env, ic_id, [
        {
            "checklist_item_id": str(q[0]["item_id"]),
            "status": "pass",
            "na_subtype": "no_data",
        }
    ])
    assert pass_with_subtype.status_code == 422


def test_unknown_status_rejected_by_schema(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env, [{"question": "Вопрос 1", "order_index": 0}]
    )
    response = _save(client, env, ic_id, [
        {"checklist_item_id": str(q[0]["item_id"]), "status": "maybe"}
    ])
    assert response.status_code == 422


def test_item_from_other_template_rejected(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env, [{"question": "Вопрос 1", "order_index": 0}]
    )
    response = _save(client, env, ic_id, [
        {"checklist_item_id": "00000000-0000-0000-0000-000000000001", "status": "pass"}
    ])
    assert response.status_code == 422


def test_cannot_complete_with_unanswered_items(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env, [{"question": "Вопрос 1", "order_index": 0}]
    )
    response = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    assert response.status_code == 409
    assert "Не все пункты" in response.json()["error"]["message"]


def test_complete_scores_pass_over_pass_plus_fail(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env,
        [
            {"question": "Вопрос 1", "order_index": 0},
            {"question": "Вопрос 2", "order_index": 1},
        ],
    )
    saved = _save(client, env, ic_id, [
        {"checklist_item_id": str(q[0]["item_id"]), "status": "pass"},
        {
            "checklist_item_id": str(q[1]["item_id"]),
            "status": "fail",
            "comment": "Ограждение отсутствует",
        },
    ])
    assert saved.status_code == 200, saved.text
    assert saved.json()["score"] == 50

    completed = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    assert completed.status_code == 200, completed.text
    assert completed.json()["score"] == 50
    assert completed.json()["violations_count"] == 1


async def test_photo_required_blocks_completion(client, env, test_session):
    ins_id, ic_id, q = _setup_inspection(
        client, env, [{"question": "Вопрос 1", "order_index": 0}]
    )
    test_session.add(
        ChecklistItemFlags(
            item_id=q[0]["item_id"],
            stop_work=False,
            gross_violation=False,
            photo_required_yes=True,
            photo_required_no=False,
            allow_na=True,
        )
    )
    await test_session.commit()

    saved = _save(client, env, ic_id, [
        {"checklist_item_id": str(q[0]["item_id"]), "status": "pass"}
    ])
    assert saved.status_code == 200, saved.text

    blocked = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    assert blocked.status_code == 409
    assert "фото" in blocked.json()["error"]["message"]
