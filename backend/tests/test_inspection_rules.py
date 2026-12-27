"""Правила сохранения ответов и завершения инспекции (Phase 6)."""
from types import SimpleNamespace

import pytest

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.checklist import ChecklistItemFlags
from src.models.checklist_type import ChecklistType
from src.models.inspection import Enterprise, InspectionItemAnswer, SubDepartment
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


def _setup_inspection(client, env, items=None, sections=None):
    if sections is None:
        sections = [items]
    checklist = client.post(
        "/api/v1/checklists/",
        headers=_auth(env.admin),
        json={
            "name": "Шаблон правил",
            "type": "workspace",
            "sections": [
                {
                    "name": f"Раздел {idx + 1}",
                    "order_index": idx,
                    "items": section_items,
                }
                for idx, section_items in enumerate(sections)
            ],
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
    q = [
        question
        for section in questions.json()["sections"]
        for question in section["questions"]
    ]

    started = client.post(f"/api/v1/inspections/{ins['id']}/start", headers=_auth(env.admin))
    assert started.status_code == 200, started.text
    return ins["id"], ic["id"], q


def _save(client, env, ic_id, answers):
    return client.post(
        f"/api/v1/inspections/checklists/{ic_id}/answers",
        headers=_auth(env.admin),
        json={"inspection_checklist_id": str(ic_id), "answers": answers},
    )


def test_empty_checklist_types_creates_workspace_only(client, env):
    response = client.post(
        "/api/v1/inspections/",
        headers=_auth(env.admin),
        json={
            "enterprise_id": str(env.ent.id),
            "checklist_types": [],
            "workplace": "Цех",
        },
    )
    assert response.status_code == 201, response.text
    data = response.json()
    assert data["checklist_types"] == ["workspace"]
    assert len(data["checklists"]) == 1
    assert data["checklists"][0]["checklist_type_code"] == "workspace"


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
        sections=[
            [{"question": "Вопрос 1", "order_index": 0}],
            [{"question": "Вопрос 2", "order_index": 1}],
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


def test_na_subtypes_count_as_pass_or_fail(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env,
        sections=[
            [{"question": "Вопрос 1", "order_index": 0}],
            [{"question": "Вопрос 2", "order_index": 0}],
            [{"question": "Вопрос 3", "order_index": 0}],
            [{"question": "Вопрос 4", "order_index": 0}],
        ],
    )
    saved = _save(client, env, ic_id, [
        {"checklist_item_id": str(q[0]["item_id"]), "status": "pass"},
        {
            "checklist_item_id": str(q[1]["item_id"]),
            "status": "na",
            "na_subtype": "not_required",
        },
        {
            "checklist_item_id": str(q[2]["item_id"]),
            "status": "na",
            "na_subtype": "cannot_check",
        },
        {
            "checklist_item_id": str(q[3]["item_id"]),
            "status": "na",
            "na_subtype": "no_data",
        },
    ])
    assert saved.status_code == 200, saved.text
    assert saved.json()["score"] == 75
    # «Н/П — Нет данных» влияет на оценку, но не считается нарушением.
    assert saved.json()["violations_count"] == 0

    completed = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    assert completed.status_code == 200, completed.text
    assert completed.json()["score"] == 75
    assert completed.json()["violations_count"] == 0


def test_fail_in_section_marks_all_section_questions_failed(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env,
        items=[
            {"question": "Вопрос 1", "order_index": 0},
            {"question": "Вопрос 2", "order_index": 1},
            {"question": "Вопрос 3", "order_index": 2},
        ],
    )
    saved = _save(client, env, ic_id, [
        {"checklist_item_id": str(q[0]["item_id"]), "status": "pass"},
        {"checklist_item_id": str(q[1]["item_id"]), "status": "pass"},
        {
            "checklist_item_id": str(q[2]["item_id"]),
            "status": "fail",
            "comment": "Нарушение",
        },
    ])
    assert saved.status_code == 200, saved.text
    assert saved.json()["score"] == 0
    assert saved.json()["violations_count"] == 1

    completed = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    assert completed.status_code == 200, completed.text
    assert completed.json()["score"] == 0


def test_no_data_na_triggers_section_fail_rule(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env,
        items=[
            {"question": "Вопрос 1", "order_index": 0},
            {"question": "Вопрос 2", "order_index": 1},
        ],
    )
    saved = _save(client, env, ic_id, [
        {"checklist_item_id": str(q[0]["item_id"]), "status": "pass"},
        {
            "checklist_item_id": str(q[1]["item_id"]),
            "status": "na",
            "na_subtype": "no_data",
        },
    ])
    assert saved.status_code == 200, saved.text
    assert saved.json()["score"] == 0
    # Оценка как «Нет», но нарушением «Н/П — Нет данных» не считается.
    assert saved.json()["violations_count"] == 0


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


async def test_photo_required_yes_does_not_require_photo_on_fail(client, env, test_session):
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
            allow_na=False,
        )
    )
    await test_session.commit()

    saved = _save(client, env, ic_id, [
        {
            "checklist_item_id": str(q[0]["item_id"]),
            "status": "fail",
            "comment": "Есть нарушение",
        }
    ])
    assert saved.status_code == 200, saved.text
    assert "Не прикреплено фото к обязательным пунктам" not in saved.json()["warnings"]

    completed = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    assert completed.status_code == 200, completed.text


async def test_photo_required_no_requires_photo_on_fail(client, env, test_session):
    ins_id, ic_id, q = _setup_inspection(
        client, env, [{"question": "Вопрос 1", "order_index": 0}]
    )
    test_session.add(
        ChecklistItemFlags(
            item_id=q[0]["item_id"],
            stop_work=False,
            gross_violation=False,
            photo_required_yes=False,
            photo_required_no=True,
            allow_na=False,
        )
    )
    await test_session.commit()

    saved = _save(client, env, ic_id, [
        {
            "checklist_item_id": str(q[0]["item_id"]),
            "status": "fail",
            "comment": "Есть нарушение",
        }
    ])
    assert saved.status_code == 200, saved.text
    assert "Не прикреплено фото к обязательным пунктам" in saved.json()["warnings"]

    blocked = client.post(f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin))
    assert blocked.status_code == 409
    assert "фото" in blocked.json()["error"]["message"]


def test_delete_answer_recomputes_score(client, env):
    ins_id, ic_id, q = _setup_inspection(
        client, env,
        sections=[
            [{"question": "Вопрос 1", "order_index": 0}],
            [{"question": "Вопрос 2", "order_index": 1}],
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
    assert saved.json()["violations_count"] == 1

    deleted = client.delete(
        f"/api/v1/inspections/checklists/{ic_id}/answers/{q[1]['item_id']}",
        headers=_auth(env.admin),
    )
    assert deleted.status_code == 204, deleted.text

    inspection = client.get(f"/api/v1/inspections/{ins_id}", headers=_auth(env.admin))
    assert inspection.status_code == 200, inspection.text
    data = inspection.json()
    assert data["score"] == 100
    assert data["violations_count"] == 0

    questions = client.get(
        f"/api/v1/inspections/{ins_id}/checklists/{ic_id}/questions",
        headers=_auth(env.admin),
    )
    assert questions.status_code == 200
    answers = {
        x["item_id"]: x.get("answer")
        for section in questions.json()["sections"]
        for x in section["questions"]
    }
    assert answers[q[1]["item_id"]] is None
    assert answers[q[0]["item_id"]]["status"] == "pass"


async def test_inspection_detail_includes_place(client, env, test_session):
    root = SubDepartment(enterprise_id=env.ent.id, name="Цех 1")
    test_session.add(root)
    await test_session.flush()
    child = SubDepartment(
        enterprise_id=env.ent.id, parent_id=root.id, name="Участок А"
    )
    test_session.add(child)
    await test_session.commit()

    created = client.post(
        "/api/v1/inspections/",
        headers=_auth(env.admin),
        json={
            "enterprise_id": str(env.ent.id),
            "department_id": str(child.id),
            "checklist_types": ["workspace"],
            "workplace": "Цех",
        },
    )
    assert created.status_code == 201, created.text
    inspection_id = created.json()["id"]

    detail = client.get(
        f"/api/v1/inspections/{inspection_id}", headers=_auth(env.admin)
    )
    assert detail.status_code == 200, detail.text
    data = detail.json()
    assert data["enterprise_name"] == "Rules Ent"
    assert data["department_path"] == ["Цех 1", "Участок А"]
    assert data["department_name"] == "Участок А"

def test_answer_idempotent_replay_and_conflict_resolution(client, env):
    from datetime import datetime, timedelta, timezone

    ins_id, ic_id, q = _setup_inspection(
        client, env, [{"question": "Вопрос 1", "order_index": 0}]
    )
    item_id = str(q[0]["item_id"])
    client_id = "11111111-1111-1111-1111-111111111111"

    first = _save(client, env, ic_id, [
        {
            "checklist_item_id": item_id,
            "status": "pass",
            "is_offline": True,
            "client_answer_id": client_id,
        }
    ])
    assert first.status_code == 200, first.text
    answer_id = first.json()["answer_ids"][item_id]

    # Повторная отправка того же локального ответа — идемпотентна.
    replay = _save(client, env, ic_id, [
        {
            "checklist_item_id": item_id,
            "status": "pass",
            "is_offline": True,
            "client_answer_id": client_id,
        }
    ])
    assert replay.status_code == 200, replay.text
    assert replay.json()["answer_ids"][item_id] == answer_id

    questions = client.get(
        f"/api/v1/inspections/{ins_id}/checklists/{ic_id}/questions",
        headers=_auth(env.admin),
    )
    answer = questions.json()["sections"][0]["questions"][0]["answer"]
    assert answer["id"] == answer_id
    assert answer["client_answer_id"] == client_id

    server_updated = datetime.fromisoformat(answer["updated_at"])
    if server_updated.tzinfo is None:
        server_updated = server_updated.replace(tzinfo=timezone.utc)
    stale_base = (server_updated - timedelta(days=1)).isoformat()

    conflict = _save(client, env, ic_id, [
        {
            "checklist_item_id": item_id,
            "status": "na",
            "na_subtype": "no_data",
            "client_answer_id": "22222222-2222-2222-2222-222222222222",
            "base_updated_at": stale_base,
        }
    ])
    assert conflict.status_code == 409, conflict.text
    body = conflict.json()["error"]
    assert body["code"] == "ANSWER_CONFLICT"
    server_state = body["details"]["conflicts"][0]["server"]
    assert server_state["status"] == "pass"
    assert server_state["id"] == answer_id

    # «Оставить локальное» — force перезаписывает серверное состояние.
    forced = _save(client, env, ic_id, [
        {
            "checklist_item_id": item_id,
            "status": "na",
            "na_subtype": "no_data",
            "client_answer_id": "22222222-2222-2222-2222-222222222222",
            "base_updated_at": stale_base,
            "force": True,
        }
    ])
    assert forced.status_code == 200, forced.text
    questions = client.get(
        f"/api/v1/inspections/{ins_id}/checklists/{ic_id}/questions",
        headers=_auth(env.admin),
    )
    answer = questions.json()["sections"][0]["questions"][0]["answer"]
    assert answer["status"] == "na"
    assert answer["na_subtype"] == "no_data"
