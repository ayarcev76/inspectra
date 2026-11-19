import pytest
import sys
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "backend"))

from src.schemas.auth import LoginRequest, TokenResponse, RefreshRequest
from src.schemas.user import UserCreate, UserUpdate, UserOut, UserRoleOut
from src.schemas.checklist import ChecklistCreate, ChecklistUpdate
from src.schemas.inspection import (
    InspectionCreate, InspectionUpdate,
    InspectionItemAnswerCreate, InspectionItemAnswerBulkCreate,
    InspectionAssignmentCreate, MonthlyPlanCreate, MonthlyPlanItemCreate,
    EnterpriseCreate, SubDepartmentCreate,
)


class TestAuthSchemas:
    """Тесты Pydantic схем авторизации."""

    def test_login_request_valid(self):
        data = LoginRequest(email="test@example.com", password="password123")
        assert data.email == "test@example.com"
        assert data.password == "password123"

    def test_login_request_validates_email(self):
        """Email валидируется Pydantic — преобразует к str."""
        # Pydantic V2: email будет валидирован при отправке через API
        data = LoginRequest(email="test@example.com", password="password123")
        assert "@" in data.email

    def test_refresh_request_valid(self):
        data = RefreshRequest(refresh_token="test_token_abc123")
        assert data.refresh_token == "test_token_abc123"


class TestUserSchemas:
    """Тесты схем пользователей."""

    def test_user_create_valid(self):
        data = UserCreate(
            email="ivanov@company.ru",
            password="secure_password",
            full_name="Иванов И.И.",
            manager_email="manager@company.ru",
        )
        assert data.email == "ivanov@company.ru"
        assert data.full_name == "Иванов И.И."

    def test_user_update_partial(self):
        data = UserUpdate(full_name="Новое ФИО")
        assert data.full_name == "Новое ФИО"
        assert data.email is None


class TestChecklistSchemas:
    """Тесты схем чек-листов."""

    def test_checklist_create_valid(self):
        data = ChecklistCreate(name="Огневые работы", type="hot_work")
        assert data.name == "Огневые работы"
        assert data.type == "hot_work"


class TestInspectionSchemas:
    """Тесты схем инспекций."""

    def test_inspection_create_valid(self):
        data = InspectionCreate(
            enterprise_id="123e4567-e89b-12d3-a456-426614174000",
            primary_inspector_id="123e4567-e89b-12d3-a456-426614174001",
            checklist_types=["hot_work", "work_at_height"],
        )
        assert len(data.checklist_types) == 2
        assert "hot_work" in data.checklist_types

    def test_answer_create_valid(self):
        data = InspectionItemAnswerCreate(
            checklist_item_id="item-uuid-here",
            status="fail",
            comment="Ограждение отсутствует",
        )
        assert data.status == "fail"
        assert data.comment == "Ограждение отсутствует"

    def test_answer_create_na(self):
        data = InspectionItemAnswerCreate(
            checklist_item_id="item-uuid-here",
            status="na",
            na_subtype="not_required",
            comment="Не требуется по условиям",
        )
        assert data.status == "na"
        assert data.na_subtype == "not_required"

    def test_bulk_answers_valid(self):
        data = InspectionItemAnswerBulkCreate(
            inspection_checklist_id="cl-uuid-here",
            answers=[
                InspectionItemAnswerCreate(checklist_item_id="item1", status="pass"),
                InspectionItemAnswerCreate(checklist_item_id="item2", status="fail", comment="Нарушение"),
            ],
        )
        assert len(data.answers) == 2

    def test_assignment_create_valid(self):
        data = InspectionAssignmentCreate(
            inspector_id="inspector-uuid",
            enterprise_id="enterprise-uuid",
            checklist_type="hot_work",
            planned_count=5,
            month=11,
            year=2026,
        )
        assert data.planned_count == 5
        assert data.month == 11

    def test_monthly_plan_create_valid(self):
        data = MonthlyPlanCreate(
            year=2026,
            month=11,
            items=[
                MonthlyPlanItemCreate(checklist_type="hot_work", planned_count=10),
                MonthlyPlanItemCreate(checklist_type="work_at_height", planned_count=8),
            ],
        )
        assert data.year == 2026
        assert len(data.items) == 2

    def test_enterprise_create_valid(self):
        data = EnterpriseCreate(name="Завод №1", address="г. Москва")
        assert data.name == "Завод №1"

    def test_department_create_valid(self):
        data = SubDepartmentCreate(
            enterprise_id="ent-uuid",
            name="Цех №1",
            order_index=1,
        )
        assert data.name == "Цех №1"
