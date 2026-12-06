"""Unit tests for ChecklistService."""

import pytest
from unittest.mock import AsyncMock, MagicMock
from uuid import uuid4, UUID

from src.services.checklist_service import ChecklistService
from src.repositories.checklist_repo import ChecklistRepository, SafetyRuleRepository
from src.models.checklist import Checklist, GlobalSafetyRule


@pytest.fixture
def mock_checklist_repo():
    repo = MagicMock(spec=ChecklistRepository)
    repo.list_with_sections = AsyncMock()
    repo.get_with_sections = AsyncMock()
    repo.create_with_sections = AsyncMock()
    repo.update = AsyncMock()
    repo.delete = AsyncMock()
    repo.get_active = AsyncMock()
    return repo


@pytest.fixture
def mock_safety_rule_repo():
    repo = MagicMock(spec=SafetyRuleRepository)
    repo.list = AsyncMock()
    repo.get_by_id = AsyncMock()
    repo.create = AsyncMock()
    repo.update = AsyncMock()
    repo.delete = AsyncMock()
    repo.get_active = AsyncMock()
    return repo


@pytest.fixture
def checklist_service(mock_checklist_repo, mock_safety_rule_repo):
    return ChecklistService(mock_checklist_repo, mock_safety_rule_repo)


# ── Checklist CRUD tests ─────────────────────────────────────────

class TestListChecklists:
    async def test_list_success(self, checklist_service, mock_checklist_repo):
        mock_checklist = MagicMock(spec=Checklist)
        mock_checklist.id = uuid4()
        mock_checklist.name = "Test Checklist"
        mock_checklist_repo.list_with_sections.return_value = ([mock_checklist], 1)

        result = await checklist_service.list(skip=0, limit=10)

        assert result[1] == 1
        mock_checklist_repo.list_with_sections.assert_called_once_with(0, 10, None)

    async def test_list_with_filters(self, checklist_service, mock_checklist_repo):
        mock_checklist = MagicMock(spec=Checklist)
        mock_checklist_repo.list_with_sections.return_value = ([mock_checklist], 1)

        await checklist_service.list(filters={"checklist_type": "fire"})

        mock_checklist_repo.list_with_sections.assert_called_once()
        call_args = mock_checklist_repo.list_with_sections.call_args
        assert call_args[0][2] == {"checklist_type": "fire"}

    async def test_list_empty(self, checklist_service, mock_checklist_repo):
        mock_checklist_repo.list_with_sections.return_value = ([], 0)

        result = await checklist_service.list()
        assert result == ([], 0)


class TestGetChecklist:
    async def test_get_by_id(self, checklist_service, mock_checklist_repo):
        mock_checklist = MagicMock(spec=Checklist)
        mock_checklist.id = uuid4()
        mock_checklist_repo.get_with_sections.return_value = mock_checklist

        result = await checklist_service.get_by_id(mock_checklist.id)

        assert result == mock_checklist
        mock_checklist_repo.get_with_sections.assert_called_once()

    async def test_get_not_found(self, checklist_service, mock_checklist_repo):
        mock_checklist_repo.get_with_sections.return_value = None

        result = await checklist_service.get_by_id(uuid4())
        assert result is None


class TestCreateChecklist:
    async def test_create_success(self, checklist_service, mock_checklist_repo):
        mock_checklist = MagicMock(spec=Checklist)
        mock_checklist.id = uuid4()
        mock_checklist_repo.create_with_sections.return_value = mock_checklist

        sections = [
            {
                "name": "Section 1",
                "items": [
                    {"question": "Q1", "order_index": 0},
                ],
            }
        ]
        result = await checklist_service.create(
            name="Test",
            checklist_type="fire",
            sections=sections,
        )

        assert result == mock_checklist
        mock_checklist_repo.create_with_sections.assert_called_once_with(
            "Test", "fire", sections
        )


class TestUpdateChecklist:
    async def test_update_name(self, checklist_service, mock_checklist_repo):
        mock_checklist = MagicMock(spec=Checklist)
        mock_checklist.id = uuid4()
        mock_checklist_repo.update.return_value = mock_checklist

        result = await checklist_service.update(
            mock_checklist.id, name="Updated Name"
        )

        assert result == mock_checklist
        mock_checklist_repo.update.assert_called_once_with(
            mock_checklist.id, name="Updated Name"
        )

    async def test_update_no_changes(self, checklist_service, mock_checklist_repo):
        mock_checklist = MagicMock(spec=Checklist)
        mock_checklist_repo.get_with_sections.return_value = mock_checklist

        result = await checklist_service.update(uuid4())
        assert result == mock_checklist
        mock_checklist_repo.get_with_sections.assert_called_once()


class TestDeleteChecklist:
    async def test_delete_success(self, checklist_service, mock_checklist_repo):
        mock_checklist_repo.delete.return_value = True
        result = await checklist_service.delete(uuid4())
        assert result is True

    async def test_delete_not_found(self, checklist_service, mock_checklist_repo):
        mock_checklist_repo.delete.return_value = False
        result = await checklist_service.delete(uuid4())
        assert result is False


class TestGetActive:
    async def test_get_active(self, checklist_service, mock_checklist_repo):
        mock_checklist = MagicMock(spec=Checklist)
        mock_checklist_repo.get_active.return_value = [mock_checklist]

        result = await checklist_service.get_active()
        assert result == [mock_checklist]


# ── Safety Rules tests ───────────────────────────────────────────

class TestListSafetyRules:
    async def test_list_all(self, checklist_service, mock_safety_rule_repo):
        mock_rule = MagicMock(spec=GlobalSafetyRule)
        mock_safety_rule_repo.list.return_value = ([mock_rule], 1)

        result = await checklist_service.list_safety_rules()
        assert result[1] == 1

    async def test_list_filter_active(self, checklist_service, mock_safety_rule_repo):
        mock_safety_rule_repo.list.return_value = ([], 0)

        await checklist_service.list_safety_rules(is_active=True)
        mock_safety_rule_repo.list.assert_called_once()
        call_kwargs = mock_safety_rule_repo.list.call_args.kwargs
        assert call_kwargs["filters"] == {"is_active": True}


class TestSafetyRuleCRUD:
    async def test_create_safety_rule(self, checklist_service, mock_safety_rule_repo):
        mock_rule = MagicMock(spec=GlobalSafetyRule)
        mock_rule.id = uuid4()
        mock_safety_rule_repo.create.return_value = mock_rule

        result = await checklist_service.create_safety_rule(
            name="Fire Safety",
            code="fire_001",
            description="Test rule",
        )

        assert result == mock_rule
        mock_safety_rule_repo.create.assert_called_once_with(
            name="Fire Safety",
            code="fire_001",
            description="Test rule",
        )

    async def test_update_safety_rule(self, checklist_service, mock_safety_rule_repo):
        mock_rule = MagicMock(spec=GlobalSafetyRule)
        mock_rule.id = uuid4()
        mock_safety_rule_repo.update.return_value = mock_rule

        result = await checklist_service.update_safety_rule(
            mock_rule.id,
            name="Updated",
            is_active=False,
        )

        assert result == mock_rule
        mock_safety_rule_repo.update.assert_called_once_with(
            mock_rule.id,
            name="Updated",
            is_active=False,
        )

    async def test_delete_safety_rule(self, checklist_service, mock_safety_rule_repo):
        mock_safety_rule_repo.delete.return_value = True
        result = await checklist_service.delete_safety_rule(uuid4())
        assert result is True

    async def test_get_active_safety_rules(self, checklist_service, mock_safety_rule_repo):
        mock_rule = MagicMock(spec=GlobalSafetyRule)
        mock_safety_rule_repo.get_active.return_value = [mock_rule]

        result = await checklist_service.get_active_safety_rules()
        assert result == [mock_rule]
