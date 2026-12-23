"""Push-подписки браузеров и FCM-токены мобильных устройств."""
from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.user import User


def _auth(user: User) -> dict:
    token = create_access_token({
        "sub": str(user.id),
        "roles": [],
        "pv": password_fingerprint(user.password_hash),
    })
    return {"Authorization": f"Bearer {token}"}


async def _create_user(session, email: str) -> User:
    user = User(
        email=email,
        password_hash=hash_password("secret123"),
        full_name=email,
        is_active=True,
    )
    session.add(user)
    await session.commit()
    await session.refresh(user)
    return user


async def test_push_subscriptions_lifecycle(client, test_session):
    user = await _create_user(test_session, "push_user@test.com")
    headers = _auth(user)

    # Без авторизации недоступно
    assert client.get("/api/v1/push/status").status_code == 401

    config = client.get("/api/v1/push/web/config", headers=headers)
    assert config.status_code == 200
    assert "enabled" in config.json()
    assert "public_key" in config.json()

    status = client.get("/api/v1/push/status", headers=headers)
    assert status.status_code == 200
    data = status.json()
    assert data["web_subscriptions"] == 0
    assert data["mobile_tokens"] == 0
    assert "web_push_configured" in data
    assert "fcm_configured" in data

    subscribe = client.post(
        "/api/v1/push/web/subscribe",
        headers=headers,
        json={
            "endpoint": "https://push.example/endpoint-1",
            "p256dh": "p256dh-key",
            "auth": "auth-secret",
            "user_agent": "test-browser",
        },
    )
    assert subscribe.status_code == 200, subscribe.text

    register = client.post(
        "/api/v1/push/mobile/register",
        headers=headers,
        json={"token": "fcm-token-1", "platform": "android", "device_id": "device-1"},
    )
    assert register.status_code == 200, register.text

    status = client.get("/api/v1/push/status", headers=headers).json()
    assert status["web_subscriptions"] == 1
    assert status["mobile_tokens"] == 1

    # Повторная подписка того же браузера не создаёт дубль
    again = client.post(
        "/api/v1/push/web/subscribe",
        headers=headers,
        json={
            "endpoint": "https://push.example/endpoint-1",
            "p256dh": "p256dh-key-2",
            "auth": "auth-secret-2",
        },
    )
    assert again.status_code == 200
    status = client.get("/api/v1/push/status", headers=headers).json()
    assert status["web_subscriptions"] == 1

    unsubscribe = client.request(
        "DELETE",
        "/api/v1/push/web/subscribe",
        headers=headers,
        json={"endpoint": "https://push.example/endpoint-1"},
    )
    assert unsubscribe.status_code == 204
    unregister = client.request(
        "DELETE",
        "/api/v1/push/mobile/register",
        headers=headers,
        json={"token": "fcm-token-1"},
    )
    assert unregister.status_code == 204

    status = client.get("/api/v1/push/status", headers=headers).json()
    assert status["web_subscriptions"] == 0
    assert status["mobile_tokens"] == 0


async def test_push_validation(client, test_session):
    user = await _create_user(test_session, "push_validation@test.com")
    headers = _auth(user)

    response = client.post(
        "/api/v1/push/web/subscribe",
        headers=headers,
        json={"endpoint": "", "p256dh": "", "auth": ""},
    )
    assert response.status_code == 422

    response = client.post(
        "/api/v1/push/mobile/register",
        headers=headers,
        json={"token": "   "},
    )
    assert response.status_code == 422
