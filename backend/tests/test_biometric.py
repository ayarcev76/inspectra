"""Интеграционные тесты биометрического входа с подписью challenge."""
import base64
from datetime import datetime, timedelta, timezone

import pytest
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, rsa
from sqlalchemy import select

from src.core.security import hash_password
from src.models.biometric import BiometricDevice
from src.models.user import User, UserRoleEntry


def _keypair():
    private_key = ec.generate_private_key(ec.SECP256R1())
    public_der = private_key.public_key().public_bytes(
        encoding=serialization.Encoding.DER,
        format=serialization.PublicFormat.SubjectPublicKeyInfo,
    )
    return private_key, base64.b64encode(public_der).decode("ascii")


def _sign(private_key, challenge: str) -> str:
    signature = private_key.sign(
        challenge.encode("utf-8"), ec.ECDSA(hashes.SHA256())
    )
    return base64.b64encode(signature).decode("ascii")


@pytest.fixture
async def bio_user(test_session):
    user = User(
        email="bio@test.com",
        password_hash=hash_password("StrongPass123"),
        full_name="Bio User",
        is_active=True,
    )
    test_session.add(user)
    await test_session.flush()
    test_session.add(UserRoleEntry(user_id=user.id, role="inspector"))
    await test_session.commit()
    await test_session.refresh(user)
    return user


async def _login_tokens(test_client):
    response = await test_client.post(
        "/api/v1/auth/login",
        json={"email": "bio@test.com", "password": "StrongPass123"},
    )
    assert response.status_code == 200, response.text
    return response.json()


async def _register(test_client, token, device_id, public_key):
    return await test_client.post(
        "/api/v1/auth/biometric/register",
        headers={"Authorization": f"Bearer {token}"},
        json={
            "device_id": device_id,
            "device_type": "android",
            "public_key": public_key,
        },
    )


async def test_register_and_login_with_signed_challenge(
    test_client, bio_user, test_session
):
    tokens = await _login_tokens(test_client)
    private_key, public_key = _keypair()

    reg = await _register(test_client, tokens["access_token"], "device-1", public_key)
    assert reg.status_code == 201, reg.text

    device = (
        await test_session.execute(
            select(BiometricDevice).where(BiometricDevice.device_id == "device-1")
        )
    ).scalar_one()
    assert device.user_id == bio_user.id
    assert device.public_key == public_key
    assert device.is_active is True

    # Challenge публичный — без access-токена.
    challenge_resp = await test_client.post(
        "/api/v1/auth/biometric/challenge", json={"device_id": "device-1"}
    )
    assert challenge_resp.status_code == 200, challenge_resp.text
    challenge = challenge_resp.json()["challenge"]
    assert challenge.startswith("inspectra-biometric-v1:device-1:")
    assert challenge_resp.json()["expires_in"] == 60

    signature = _sign(private_key, challenge)
    login = await test_client.post(
        "/api/v1/auth/biometric/login",
        json={
            "device_id": "device-1",
            "challenge": challenge,
            "signature": signature,
        },
    )
    assert login.status_code == 200, login.text
    data = login.json()
    assert data["user"]["email"] == "bio@test.com"
    assert data["access_token"]
    assert data["refresh_token"]

    # Повторная отправка того же challenge (replay) отклоняется.
    replay = await test_client.post(
        "/api/v1/auth/biometric/login",
        json={
            "device_id": "device-1",
            "challenge": challenge,
            "signature": signature,
        },
    )
    assert replay.status_code == 401


async def test_wrong_signature_and_unknown_device_rejected(test_client, bio_user):
    tokens = await _login_tokens(test_client)
    private_key, public_key = _keypair()
    other_key, _ = _keypair()
    await _register(test_client, tokens["access_token"], "device-2", public_key)

    challenge_resp = await test_client.post(
        "/api/v1/auth/biometric/challenge", json={"device_id": "device-2"}
    )
    challenge = challenge_resp.json()["challenge"]

    bad_sig = await test_client.post(
        "/api/v1/auth/biometric/login",
        json={
            "device_id": "device-2",
            "challenge": challenge,
            "signature": _sign(other_key, challenge),
        },
    )
    assert bad_sig.status_code == 401

    still_valid = await test_client.post(
        "/api/v1/auth/biometric/login",
        json={
            "device_id": "device-2",
            "challenge": challenge,
            "signature": _sign(private_key, challenge),
        },
    )
    assert still_valid.status_code == 200, still_valid.text

    unknown = await test_client.post(
        "/api/v1/auth/biometric/challenge", json={"device_id": "unknown-device"}
    )
    assert unknown.status_code == 404

    wrong_challenge = await test_client.post(
        "/api/v1/auth/biometric/login",
        json={
            "device_id": "device-2",
            "challenge": "inspectra-biometric-v1:device-2:fake",
            "signature": _sign(private_key, "inspectra-biometric-v1:device-2:fake"),
        },
    )
    assert wrong_challenge.status_code == 401


async def test_expired_challenge_rejected(test_client, bio_user, test_session):
    tokens = await _login_tokens(test_client)
    private_key, public_key = _keypair()
    await _register(test_client, tokens["access_token"], "device-3", public_key)

    challenge = (
        await test_client.post(
            "/api/v1/auth/biometric/challenge", json={"device_id": "device-3"}
        )
    ).json()["challenge"]

    device = (
        await test_session.execute(
            select(BiometricDevice).where(BiometricDevice.device_id == "device-3")
        )
    ).scalar_one()
    device.challenge_expires_at = datetime.now(timezone.utc) - timedelta(seconds=1)
    await test_session.commit()

    response = await test_client.post(
        "/api/v1/auth/biometric/login",
        json={
            "device_id": "device-3",
            "challenge": challenge,
            "signature": _sign(private_key, challenge),
        },
    )
    assert response.status_code == 401


async def test_invalid_public_key_and_foreign_device_conflict(
    test_client, bio_user, test_session
):
    tokens = await _login_tokens(test_client)
    _, public_key = _keypair()

    rsa_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    rsa_der = rsa_key.public_key().public_bytes(
        encoding=serialization.Encoding.DER,
        format=serialization.PublicFormat.SubjectPublicKeyInfo,
    )
    bad = await _register(
        test_client,
        tokens["access_token"],
        "device-rsa",
        base64.b64encode(rsa_der).decode("ascii"),
    )
    assert bad.status_code == 400

    garbage = await _register(
        test_client, tokens["access_token"], "device-x", "!" * 40
    )
    assert garbage.status_code == 400

    other = User(
        email="other-bio@test.com",
        password_hash=hash_password("StrongPass123"),
        full_name="Other",
        is_active=True,
    )
    test_session.add(other)
    await test_session.commit()

    reg = await _register(test_client, tokens["access_token"], "device-conflict", public_key)
    assert reg.status_code == 201
    device = (
        await test_session.execute(
            select(BiometricDevice).where(BiometricDevice.device_id == "device-conflict")
        )
    ).scalar_one()
    device.user_id = other.id
    await test_session.commit()

    conflict = await _register(
        test_client, tokens["access_token"], "device-conflict", public_key
    )
    assert conflict.status_code == 409


async def test_challenge_rate_limited(test_client, bio_user):
    tokens = await _login_tokens(test_client)
    _, public_key = _keypair()
    await _register(test_client, tokens["access_token"], "device-rl", public_key)

    for _ in range(10):
        resp = await test_client.post(
            "/api/v1/auth/biometric/challenge", json={"device_id": "device-rl"}
        )
        assert resp.status_code == 200

    limited = await test_client.post(
        "/api/v1/auth/biometric/challenge", json={"device_id": "device-rl"}
    )
    assert limited.status_code == 429
    assert "Retry-After" in limited.headers


async def test_password_change_revokes_biometric_devices(test_client, bio_user):
    tokens = await _login_tokens(test_client)
    _, public_key = _keypair()
    await _register(test_client, tokens["access_token"], "device-revoke", public_key)

    changed = await test_client.post(
        "/api/v1/users/me/change-password",
        headers={"Authorization": f"Bearer {tokens['access_token']}"},
        json={"current_password": "StrongPass123", "new_password": "NewStrongPass456"},
    )
    assert changed.status_code == 200, changed.text

    challenge = await test_client.post(
        "/api/v1/auth/biometric/challenge", json={"device_id": "device-revoke"}
    )
    assert challenge.status_code == 404


async def test_biometric_feature_flag_disables_endpoints(
    test_client, bio_user, monkeypatch
):
    from src.config import settings

    monkeypatch.setattr(settings, "BIOMETRIC_ENABLED", False)
    _, public_key = _keypair()
    resp = await test_client.post(
        "/api/v1/auth/biometric/challenge", json={"device_id": "device-flag"}
    )
    assert resp.status_code == 404
    login = await test_client.post(
        "/api/v1/auth/biometric/login",
        json={
            "device_id": "device-flag",
            "challenge": "x" * 20,
            "signature": "y" * 20,
        },
    )
    assert login.status_code == 404
