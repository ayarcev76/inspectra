"""Зависимости пунктов чек-листа и автоответы."""
from types import SimpleNamespace

import pytest

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.checklist_type import ChecklistType
from src.models.inspection import Enterprise
from src.models.organization import Organization
from src.models.user import User, UserRoleEntry
from src.services.checklist_dependencies import (
    DependencyValidationError,
    compute_auto_answers,
    validate_dependencies,
)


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
        email="deps_admin@test.com",
        password_hash=hash_password("Test12345"),
        full_name="Admin",
        is_active=True,
    )
    test_session.add(admin)
    await test_session.flush()
    test_session.add(UserRoleEntry(user_id=admin.id, role="admin", scope_level="admin"))

    org = Organization(name="Deps Org")
    test_session.add(org)
    await test_session.flush()
    ent = Enterprise(name="Deps Ent", organization_id=org.id)
    test_session.add(ent)
    test_session.add(ChecklistType(code="workspace", name="Рабочее место"))
    await test_session.commit()
    return SimpleNamespace(admin=admin, ent=ent)


def _dep(trigger, dependent, auto_status="na", auto_na_subtype="no_data", **kwargs):
    return {
        "trigger_item_id": trigger,
        "dependent_item_id": dependent,
        "trigger_status": kwargs.get("trigger_status", "fail"),
        "auto_status": auto_status,
        "auto_na_subtype": auto_na_subtype,
    }


# ── Чистая логика ──────────────────────────────────────────────────────


def test_validate_rejects_self_cycle_duplicates_and_bad_auto():
    with pytest.raises(DependencyValidationError):
        validate_dependencies([_dep("a", "a")])
    with pytest.raises(DependencyValidationError):
        validate_dependencies([_dep("a", "b"), _dep("b", "a")])
    with pytest.raises(DependencyValidationError):
        validate_dependencies([_dep("a", "b"), _dep("a", "b")])
    with pytest.raises(DependencyValidationError):
        validate_dependencies([_dep("a", "b", auto_status="na", auto_na_subtype=None)])
    with pytest.raises(DependencyValidationError):
        validate_dependencies([_dep("a", "b", auto_status="pass", auto_na_subtype="no_data")])
    with pytest.raises(DependencyValidationError):
        validate_dependencies([
            _dep("a", "b", auto_status="pass", auto_na_subtype=None),
            _dep("c", "b", auto_status="fail", auto_na_subtype=None),
        ])


def test_compute_applies_clears_chains_and_multiple_triggers():
    deps = [
        _dep("a", "b", auto_status="fail", auto_na_subtype=None),
        _dep("b", "c", auto_status="na", auto_na_subtype="no_data"),
        _dep("d", "c", auto_status="na", auto_na_subtype="no_data"),
    ]

    # Цепочка: A fail -> B auto fail -> C auto na.
    result = compute_auto_answers(
        deps,
        {"a": {"status": "fail", "comment": "x", "is_auto": False}},
    )
    assert result["b"]["status"] == "fail" and result["b"]["is_auto"] is True
    assert result["c"]["status"] == "na" and result["c"]["na_subtype"] == "no_data"
    assert result["c"]["is_auto"] is True

    # Смена триггера -> автоответы очищаются.
    cleared = compute_auto_answers(
        deps,
        {
            "a": {"status": "pass", "comment": None, "is_auto": False},
            "b": {"status": "fail", "is_auto": True},
            "c": {"status": "na", "na_subtype": "no_data", "is_auto": True},
        },
    )
    assert "b" not in cleared and "c" not in cleared

    # Несколько триггеров (ИЛИ): активен один — автоответ остаётся.
    multiple = compute_auto_answers(
        deps,
        {
            "a": {"status": "pass", "is_auto": False},
            "d": {"status": "fail", "comment": "x", "is_auto": False},
        },
    )
    assert multiple["c"]["status"] == "na"

    # Ручной ответ триггера сохраняется, автоответы с is_auto пересчитываются.
    manual = compute_auto_answers(
        [_dep("a", "b")],
        {
            "a": {"status": "pass", "comment": None, "is_auto": False},
            "b": {"status": "na", "na_subtype": "no_data", "is_auto": True},
        },
    )
    assert manual["a"]["status"] == "pass"
    assert "b" not in manual


def test_validate_allows_different_auto_for_mutually_exclusive_triggers():
    # Разные ответы на один главный вопрос взаимоисключающи.
    validate_dependencies([
        _dep("main", "dep", auto_status="fail", auto_na_subtype=None,
             trigger_status="pass"),
        _dep("main", "dep", auto_status="pass", auto_na_subtype=None,
             trigger_status="fail"),
    ])
    validate_dependencies([
        _dep("main", "dep", auto_status="pass", auto_na_subtype=None,
             trigger_status="na:not_required"),
        _dep("main", "dep", auto_status="fail", auto_na_subtype=None,
             trigger_status="na:no_data"),
    ])

    # Пересекающиеся триггеры с разными автоответами запрещены.
    with pytest.raises(DependencyValidationError):
        validate_dependencies([
            _dep("main", "dep", auto_status="pass", auto_na_subtype=None,
                 trigger_status="na"),
            _dep("main", "dep", auto_status="fail", auto_na_subtype=None,
                 trigger_status="na:no_data"),
        ])


def test_trigger_na_subtype_matches_only_selected_reason():
    deps = [_dep("a", "b", trigger_status="na:no_data")]

    # Другая причина Н/П не запускает зависимость.
    other = compute_auto_answers(
        deps,
        {"a": {"status": "na", "na_subtype": "not_required", "is_auto": False}},
    )
    assert "b" not in other

    # Выбранная причина Н/П запускает зависимость.
    same = compute_auto_answers(
        deps,
        {"a": {"status": "na", "na_subtype": "no_data", "is_auto": False}},
    )
    assert same["b"]["status"] == "na"
    assert same["b"]["is_auto"] is True

    # Разные ответы на главный вопрос могут давать разные автоответы.
    conditional = [
        _dep("a", "b", auto_status="fail", auto_na_subtype=None,
             trigger_status="pass"),
        _dep("a", "b", auto_status="pass", auto_na_subtype=None,
             trigger_status="fail"),
    ]
    pass_answer = compute_auto_answers(
        conditional,
        {"a": {"status": "pass", "is_auto": False}},
    )
    assert pass_answer["b"]["status"] == "fail"
    fail_answer = compute_auto_answers(
        conditional,
        {"a": {"status": "fail", "is_auto": False}},
    )
    assert fail_answer["b"]["status"] == "pass"

    # Все варианты ответа допустимы в валидации.
    for trigger in (
        "pass",
        "fail",
        "na",
        "na:not_required",
        "na:no_data",
        "na:cannot_check",
    ):
        validate_dependencies([
            _dep("a", "b", auto_status="pass", auto_na_subtype=None,
                 trigger_status=trigger)
        ])


# ── API ────────────────────────────────────────────────────────────────


def _create_checklist(client, env, items, dependencies=None):
    response = client.post(
        "/api/v1/checklists/",
        headers=_auth(env.admin),
        json={
            "name": "Шаблон зависимостей",
            "type": "workspace",
            "sections": [{"name": "Раздел", "order_index": 0, "items": items}],
            "dependencies": dependencies or [],
        },
    )
    return response


def _start_inspection(client, env):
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
    started = client.post(
        f"/api/v1/inspections/{ins['id']}/start",
        headers=_auth(env.admin),
    )
    assert started.status_code == 200, started.text
    return ins["id"], ic["id"]


def _get_questions(client, env, ins_id, ic_id):
    response = client.get(
        f"/api/v1/inspections/{ins_id}/checklists/{ic_id}/questions",
        headers=_auth(env.admin),
    )
    assert response.status_code == 200, response.text
    body = response.json()
    items = {}
    for section in body["sections"]:
        for q in section["questions"]:
            items[q["question"]] = q
    return body, items


def _save(client, env, ic_id, answers, expect=200):
    response = client.post(
        f"/api/v1/inspections/checklists/{ic_id}/answers",
        headers=_auth(env.admin),
        json={"inspection_checklist_id": str(ic_id), "answers": answers},
    )
    assert response.status_code == expect, response.text
    return response.json() if expect == 200 else response


def test_template_dependencies_roundtrip_and_validation(client, env):
    created = _create_checklist(
        client,
        env,
        [
            {"question": "Главный", "order_index": 0, "client_item_id": "main"},
            {"question": "Зависимый", "order_index": 1, "client_item_id": "dep"},
        ],
        [{
            "trigger_client_item_id": "main",
            "dependent_client_item_id": "dep",
            "trigger_status": "fail",
            "auto_status": "na",
            "auto_na_subtype": "no_data",
        }],
    )
    assert created.status_code == 201, created.text
    checklist = created.json()
    assert len(checklist["dependencies"]) == 1
    dep = checklist["dependencies"][0]
    assert dep["auto_status"] == "na"
    assert dep["auto_na_subtype"] == "no_data"

    # Чтение шаблона сохраняет зависимости.
    fetched = client.get(
        f"/api/v1/checklists/{checklist['id']}", headers=_auth(env.admin)
    )
    assert fetched.status_code == 200
    assert len(fetched.json()["dependencies"]) == 1

    # Цикл запрещён.
    cyclic = _create_checklist(
        client,
        env,
        [
            {"question": "A", "order_index": 0, "client_item_id": "a"},
            {"question": "B", "order_index": 1, "client_item_id": "b"},
        ],
        [
            {
                "trigger_client_item_id": "a",
                "dependent_client_item_id": "b",
                "auto_status": "na",
                "auto_na_subtype": "no_data",
            },
            {
                "trigger_client_item_id": "b",
                "dependent_client_item_id": "a",
                "auto_status": "na",
                "auto_na_subtype": "no_data",
            },
        ],
    )
    assert cyclic.status_code == 422

    # Правка шаблона (новая версия) сохраняет зависимости с новыми id пунктов.
    update = client.put(
        f"/api/v1/checklists/{checklist['id']}",
        headers=_auth(env.admin),
        json={
            "name": "Шаблон зависимостей",
            "type_code": "workspace",
            "sections": [{
                "name": "Раздел",
                "order_index": 0,
                "items": [
                    {"question": "Главный", "order_index": 0, "client_item_id": "main2"},
                    {"question": "Зависимый", "order_index": 1, "client_item_id": "dep2"},
                ],
            }],
            "dependencies": [{
                "trigger_client_item_id": "main2",
                "dependent_client_item_id": "dep2",
                "auto_status": "na",
                "auto_na_subtype": "no_data",
            }],
        },
    )
    assert update.status_code == 200, update.text
    new_version = update.json()
    assert new_version["id"] != checklist["id"]
    assert len(new_version["dependencies"]) == 1
    assert new_version["dependencies"][0]["trigger_item_id"] != dep["trigger_item_id"]


def test_auto_answer_lock_and_clear(client, env):
    created = _create_checklist(
        client,
        env,
        [
            {"question": "Главный", "order_index": 0, "client_item_id": "main"},
            {"question": "Зависимый", "order_index": 1, "client_item_id": "dep"},
        ],
        [{
            "trigger_client_item_id": "main",
            "dependent_client_item_id": "dep",
            "trigger_status": "fail",
            "auto_status": "na",
            "auto_na_subtype": "no_data",
        }],
    )
    assert created.status_code == 201, created.text
    ins_id, ic_id = _start_inspection(client, env)

    body, items = _get_questions(client, env, ins_id, ic_id)
    assert len(body["dependencies"]) == 1
    main_id = items["Главный"]["item_id"]
    dep_id = items["Зависимый"]["item_id"]

    saved = _save(client, env, ic_id, [{
        "checklist_item_id": main_id,
        "status": "fail",
        "comment": "Не выполнено условие",
    }])
    # Сервер вернул id и для автоответа.
    assert dep_id in saved["answer_ids"]

    _, items = _get_questions(client, env, ins_id, ic_id)
    dep_answer = items["Зависимый"]["answer"]
    assert dep_answer["status"] == "na"
    assert dep_answer["na_subtype"] == "no_data"
    assert dep_answer["is_auto"] is True

    # Заблокированный автоответ нельзя перезаписать ручным.
    _save(client, env, ic_id, [{
        "checklist_item_id": dep_id,
        "status": "pass",
    }])
    _, items = _get_questions(client, env, ins_id, ic_id)
    assert items["Зависимый"]["answer"]["status"] == "na"
    assert items["Зависимый"]["answer"]["is_auto"] is True

    # Смена ответа на главный очищает автоответ.
    _save(client, env, ic_id, [{
        "checklist_item_id": main_id,
        "status": "pass",
    }])
    _, items = _get_questions(client, env, ins_id, ic_id)
    assert items["Зависимый"]["answer"] is None

    # Повторный fail снова ставит автоответ; удаление главного ответа его снимает.
    _save(client, env, ic_id, [{
        "checklist_item_id": main_id,
        "status": "fail",
        "comment": "Снова нарушение",
    }])
    _, items = _get_questions(client, env, ins_id, ic_id)
    assert items["Зависимый"]["answer"]["is_auto"] is True

    deleted = client.delete(
        f"/api/v1/inspections/checklists/{ic_id}/answers/{main_id}",
        headers=_auth(env.admin),
    )
    assert deleted.status_code == 204, deleted.text
    _, items = _get_questions(client, env, ins_id, ic_id)
    assert items["Зависимый"]["answer"] is None


def test_chain_multiple_triggers_and_auto_fail_completion(client, env):
    created = _create_checklist(
        client,
        env,
        [
            {"question": "A", "order_index": 0, "client_item_id": "a"},
            {"question": "B", "order_index": 1, "client_item_id": "b"},
            {"question": "C", "order_index": 2, "client_item_id": "c"},
        ],
        [
            {
                "trigger_client_item_id": "a",
                "dependent_client_item_id": "b",
                "auto_status": "fail",
                "auto_na_subtype": None,
            },
            {
                "trigger_client_item_id": "b",
                "dependent_client_item_id": "c",
                "auto_status": "na",
                "auto_na_subtype": "no_data",
            },
        ],
    )
    assert created.status_code == 201, created.text
    ins_id, ic_id = _start_inspection(client, env)
    _, items = _get_questions(client, env, ins_id, ic_id)
    a_id = items["A"]["item_id"]

    _save(client, env, ic_id, [{
        "checklist_item_id": a_id,
        "status": "fail",
        "comment": "A не выполнено",
    }])
    _, items = _get_questions(client, env, ins_id, ic_id)
    assert items["B"]["answer"]["status"] == "fail"
    assert items["B"]["answer"]["is_auto"] is True
    assert items["C"]["answer"]["status"] == "na"
    assert items["C"]["answer"]["is_auto"] is True

    # Авто-«faill» без комментария не блокирует завершение инспекции.
    completed = client.post(
        f"/api/v1/inspections/{ins_id}/complete", headers=_auth(env.admin)
    )
    assert completed.status_code == 200, completed.text


def test_dependency_trigger_yes_works(client, env):
    created = _create_checklist(
        client,
        env,
        [
            {"question": "Главный", "order_index": 0, "client_item_id": "main"},
            {"question": "Зависимый", "order_index": 1, "client_item_id": "dep"},
        ],
        [{
            "trigger_client_item_id": "main",
            "dependent_client_item_id": "dep",
            "trigger_status": "pass",
            "auto_status": "na",
            "auto_na_subtype": "no_data",
        }],
    )
    assert created.status_code == 201, created.text
    ins_id, ic_id = _start_inspection(client, env)
    _, items = _get_questions(client, env, ins_id, ic_id)
    main_id = items["Главный"]["item_id"]

    # Ответ «Да» на главный вопрос запускает зависимость.
    _save(client, env, ic_id, [{
        "checklist_item_id": main_id,
        "status": "pass",
    }])
    _, items = _get_questions(client, env, ins_id, ic_id)
    assert items["Зависимый"]["answer"]["status"] == "na"
    assert items["Зависимый"]["answer"]["is_auto"] is True

    # Ответ «Нет» на главный вопрос очищает автоответ.
    _save(client, env, ic_id, [{
        "checklist_item_id": main_id,
        "status": "fail",
        "comment": "Нарушение",
    }])
    _, items = _get_questions(client, env, ins_id, ic_id)
    assert items["Зависимый"]["answer"] is None


def test_delete_template_with_dependencies(client, env):
    created = _create_checklist(
        client,
        env,
        [
            {"question": "Главный", "order_index": 0, "client_item_id": "main"},
            {"question": "Зависимый", "order_index": 1, "client_item_id": "dep"},
        ],
        [{
            "trigger_client_item_id": "main",
            "dependent_client_item_id": "dep",
            "auto_status": "na",
            "auto_na_subtype": "no_data",
        }],
    )
    assert created.status_code == 201, created.text
    checklist_id = created.json()["id"]

    deleted = client.delete(
        f"/api/v1/checklists/{checklist_id}", headers=_auth(env.admin)
    )
    assert deleted.status_code == 204, deleted.text
    fetched = client.get(
        f"/api/v1/checklists/{checklist_id}", headers=_auth(env.admin)
    )
    assert fetched.status_code == 404

    # Шаблон, использованный в инспекции, удалить нельзя.
    used = _create_checklist(
        client,
        env,
        [{"question": "Вопрос", "order_index": 0}],
    )
    assert used.status_code == 201, used.text
    _start_inspection(client, env)
    blocked = client.delete(
        f"/api/v1/checklists/{used.json()['id']}", headers=_auth(env.admin)
    )
    assert blocked.status_code == 409


def test_template_without_dependencies_unchanged(client, env):
    created = _create_checklist(
        client,
        env,
        [{"question": "Обычный", "order_index": 0}],
    )
    assert created.status_code == 201, created.text
    assert created.json()["dependencies"] == []

    ins_id, ic_id = _start_inspection(client, env)
    body, items = _get_questions(client, env, ins_id, ic_id)
    assert body["dependencies"] == []
    item_id = items["Обычный"]["item_id"]
    _save(client, env, ic_id, [{
        "checklist_item_id": item_id,
        "status": "pass",
    }])
    _, items = _get_questions(client, env, ins_id, ic_id)
    assert items["Обычный"]["answer"]["is_auto"] is False
