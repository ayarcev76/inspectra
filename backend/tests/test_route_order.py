"""Регрессия: статические маршруты не должны перехватываться динамическими.

Если GET /users/me объявлен после GET /users/{user_id}, запрос попадает
в динамический обработчик и падает на разборе UUID.
"""
import os
import sys

from starlette.routing import Match

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from src.main import app


def _first_match(path: str, method: str = "GET"):
    scope = {"type": "http", "path": path, "method": method, "root_path": ""}
    for route in app.router.routes:
        match, _ = route.matches(scope)
        if match == Match.FULL:
            return route
    return None


def _route_path(path: str, method: str = "GET"):
    route = _first_match(path, method)
    return getattr(route, "path", None)


def test_users_me_is_not_shadowed_by_user_id():
    assert _route_path("/api/v1/users/me") == "/api/v1/users/me"


def test_users_change_password_is_not_shadowed():
    assert _route_path("/api/v1/users/me/change-password", "POST") == "/api/v1/users/me/change-password"


def test_users_dynamic_route_still_matches_uuid():
    assert (
        _route_path("/api/v1/users/3f1a6d24-1f3b-4a1e-9c2d-8f0b6e5a7c11")
        == "/api/v1/users/{user_id}"
    )


def test_organizations_tree_is_not_shadowed_by_id():
    assert _route_path("/api/v1/organizations/tree") == "/api/v1/organizations/tree"


def test_organizations_enterprises_is_not_shadowed_by_id():
    assert _route_path("/api/v1/organizations/enterprises") == "/api/v1/organizations/enterprises"


def test_checklists_safety_rules_is_not_shadowed_by_id():
    assert _route_path("/api/v1/checklists/safety-rules") == "/api/v1/checklists/safety-rules"


def test_inspections_dynamic_route_matches_uuid():
    assert (
        _route_path("/api/v1/inspections/3f1a6d24-1f3b-4a1e-9c2d-8f0b6e5a7c11")
        == "/api/v1/inspections/{inspection_id}"
    )


def test_inspections_delete_all_is_not_shadowed():
    assert (
        _route_path("/api/v1/inspections/all", "DELETE")
        == "/api/v1/inspections/all"
    )
