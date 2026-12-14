"""Unit tests for AuthService."""

import pytest
from unittest.mock import AsyncMock, MagicMock, patch
from uuid import UUID, uuid4

from src.services.auth_service import AuthService
from src.repositories.user_repo import UserRepository
from src.models.user import User, UserRoleEntry
from src.core.security import hash_password


@pytest.fixture
def mock_user():
    """Создаём mock пользователя."""
    user_id = uuid4()
    user = MagicMock(spec=User)
    user.id = user_id
    user.email = "test@example.com"
    user.full_name = "Test User"
    user.phone = None
    user.manager_email = None
    user.is_active = True
    user.last_login = None
    user.created_at = None
    user.password_hash = hash_password("password123")

    # Роли
    role1 = MagicMock(spec=UserRoleEntry)
    role1.role = "inspector"
    role2 = MagicMock(spec=UserRoleEntry)
    role2.role = "coordinator"
    user.user_roles = [role1, role2]

    return user, user_id


@pytest.fixture
def user_repo_mock():
    """Mock UserRepository."""
    repo = MagicMock(spec=UserRepository)
    repo.get_by_email = AsyncMock()
    repo.get_with_roles = AsyncMock()
    repo.get_by_id = AsyncMock()
    repo.create_with_roles = AsyncMock()
    repo.email_exists = AsyncMock()
    repo.set_roles = AsyncMock()
    return repo


@pytest.fixture
def auth_service(user_repo_mock):
    """Создаём AuthService с mock-репозиторием."""
    return AuthService(user_repo_mock)


# ── Login tests ──────────────────────────────────────────────────

class TestLogin:
    async def test_login_success(self, auth_service, user_repo_mock, mock_user):
        user, user_id = mock_user
        user_repo_mock.get_by_email.return_value = user

        result = await auth_service.login("test@example.com", "password123")

        assert result["user"]["email"] == "test@example.com"
        assert result["user"]["full_name"] == "Test User"
        assert "access_token" in result
        assert "refresh_token" in result

    async def test_login_wrong_password(self, auth_service, user_repo_mock, mock_user):
        user, _ = mock_user
        user_repo_mock.get_by_email.return_value = user

        with pytest.raises(ValueError, match="Неверный email или пароль"):
            await auth_service.login("test@example.com", "wrong_password")

    async def test_login_user_not_found(self, auth_service, user_repo_mock):
        user_repo_mock.get_by_email.return_value = None

        with pytest.raises(ValueError, match="Неверный email или пароль"):
            await auth_service.login("unknown@example.com", "password")

    async def test_login_inactive_user(self, auth_service, user_repo_mock, mock_user):
        user, _ = mock_user
        user.is_active = False
        user_repo_mock.get_by_email.return_value = user

        with pytest.raises(ValueError, match="Неверный email или пароль"):
            await auth_service.login("test@example.com", "password123")


# ── Refresh tests ────────────────────────────────────────────────

class TestRefresh:
    async def test_refresh_success(self, auth_service, user_repo_mock, mock_user):
        user, user_id = mock_user
        user_repo_mock.get_with_roles.return_value = user

        from src.core.security import create_refresh_token, password_fingerprint

        real_token = create_refresh_token(
            {
                "sub": str(user_id),
                "roles": ["inspector", "coordinator"],
                "pv": password_fingerprint(user.password_hash),
            }
        )

        result = await auth_service.refresh(real_token)

        assert "access_token" in result
        assert "refresh_token" in result
        assert result["user"]["email"] == "test@example.com"

    async def test_refresh_invalid_token(self, auth_service, user_repo_mock):
        user_repo_mock.get_with_roles.return_value = None

        with pytest.raises(ValueError):
            await auth_service.refresh("invalid_token")


# ── Logout tests ─────────────────────────────────────────────────

class TestLogout:
    async def test_logout_success(self, auth_service, mock_user):
        from src.core.security import create_refresh_token, password_fingerprint

        user, user_id = mock_user
        token = create_refresh_token(
            {"sub": str(user_id), "roles": [], "pv": password_fingerprint(user.password_hash)}
        )
        # Не должно выбросить исключение
        await auth_service.logout(token)

    async def test_logout_blacklists_token(self, auth_service, mock_user):
        from src.core.security import create_refresh_token, password_fingerprint

        user, user_id = mock_user
        test_token = create_refresh_token(
            {"sub": str(user_id), "roles": [], "pv": password_fingerprint(user.password_hash)}
        )
        await auth_service.logout(test_token)
        assert auth_service.blacklist.is_blacklisted(test_token)

    async def test_logout_rejects_access_token(self, auth_service):
        from src.core.security import create_access_token

        access_token = create_access_token({"sub": str(uuid4())})
        with pytest.raises(ValueError):
            await auth_service.logout(access_token)


# ── Register tests ───────────────────────────────────────────────

class TestRegister:
    async def test_register_success(self, auth_service, user_repo_mock):
        user_repo_mock.email_exists.return_value = False
        user_repo_mock.create_with_roles.return_value = MagicMock(
            id=uuid4(),
            email="new@example.com",
            full_name="New User",
            phone=None,
            manager_email=None,
            is_active=True,
            last_login=None,
            created_at=None,
            user_roles=[],
        )

        result = await auth_service.register(
            email="new@example.com",
            password="NewPass12345",
            full_name="New User",
        )

        assert result["user"]["email"] == "new@example.com"

    async def test_register_email_exists(self, auth_service, user_repo_mock):
        user_repo_mock.email_exists.return_value = True

        with pytest.raises(ValueError, match="Пользователь с таким email уже существует"):
            await auth_service.register(
                email="taken@example.com",
                password="NewPass12345",
                full_name="Taken User",
            )

    async def test_register_short_password(self, auth_service, user_repo_mock):
        user_repo_mock.email_exists.return_value = False
        with pytest.raises(ValueError, match="Пароль должен содержать минимум 8 символов"):
            await auth_service.register(
                email="new@example.com",
                password="12345",
                full_name="Short Pass",
            )


# ── Profile tests ────────────────────────────────────────────────

class TestProfile:
    async def test_get_my_profile(self, auth_service, user_repo_mock, mock_user):
        user, user_id = mock_user
        user_repo_mock.get_with_roles.return_value = user

        result = await auth_service.get_my_profile(user_id)
        assert result["email"] == "test@example.com"

    async def test_get_my_profile_not_found(self, auth_service, user_repo_mock):
        user_repo_mock.get_with_roles.return_value = None

        with pytest.raises(ValueError, match="Пользователь не найден"):
            await auth_service.get_my_profile(uuid4())

    async def test_update_profile(self, auth_service, user_repo_mock, mock_user):
        user, user_id = mock_user
        user_repo_mock.get_with_roles.return_value = user
        user_repo_mock.email_exists.return_value = False

        result = await auth_service.update_profile(
            user_id,
            full_name="Updated Name",
        )
        assert result["full_name"] == "Updated Name"

    async def test_change_password_success(self, auth_service, user_repo_mock, mock_user):
        user, user_id = mock_user
        user_repo_mock.get_by_id.return_value = user

        await auth_service.change_password(
            user_id,
            current_password="password123",
            new_password="NewPass12345",
        )

    async def test_change_password_wrong_current(self, auth_service, user_repo_mock, mock_user):
        user, user_id = mock_user
        user_repo_mock.get_by_id.return_value = user

        with pytest.raises(ValueError, match="Неверный текущий пароль"):
            await auth_service.change_password(
                user_id,
                current_password="wrong",
                new_password="NewPass12345",
            )
