"""Проверка ключей и подписей для биометрического входа.

Клиент генерирует пару ключей ECDSA P-256 в аппаратном хранилище
(Android Keystore / iOS Secure Enclave), приватный ключ используется только
для подписи одноразового challenge после биометрической аутентификации.
Сервер хранит только публичный ключ в формате SubjectPublicKeyInfo (DER).
"""
import base64
import binascii

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec


def _decode_b64(value: str) -> bytes:
    if not isinstance(value, str) or not value:
        raise ValueError("Пустое значение")
    try:
        return base64.b64decode(value, validate=True)
    except (binascii.Error, ValueError):
        # Некоторые платформы отдают base64url без padding — пробуем его.
        try:
            padded = value + "=" * (-len(value) % 4)
            return base64.urlsafe_b64decode(padded)
        except (binascii.Error, ValueError):
            raise ValueError("Некорректный base64")


def validate_ec_public_key(public_key_b64: str) -> str:
    """Проверить, что это ECDSA P-256 SPKI, и вернуть нормализованный base64."""
    der = _decode_b64(public_key_b64)
    try:
        key = serialization.load_der_public_key(der)
    except (ValueError, TypeError):
        raise ValueError("Некорректный публичный ключ устройства")

    if not isinstance(key, ec.EllipticCurvePublicKey):
        raise ValueError("Поддерживается только ECDSA-ключ устройства")
    if not isinstance(key.curve, ec.SECP256R1):
        raise ValueError("Поддерживается только кривая P-256")

    normalized = key.public_bytes(
        encoding=serialization.Encoding.DER,
        format=serialization.PublicFormat.SubjectPublicKeyInfo,
    )
    # Проверяем, что ключ действительно пригоден для проверки подписи.
    return base64.b64encode(normalized).decode("ascii")


def verify_ec_signature(public_key_b64: str, message: str, signature_b64: str) -> bool:
    """Проверить ECDSA(SHA-256) подпись сообщения публичным ключом устройства."""
    try:
        der = _decode_b64(public_key_b64)
        key = serialization.load_der_public_key(der)
        if not isinstance(key, ec.EllipticCurvePublicKey):
            return False
        signature = _decode_b64(signature_b64)
        key.verify(
            signature,
            message.encode("utf-8"),
            ec.ECDSA(hashes.SHA256()),
        )
        return True
    except (ValueError, InvalidSignature, TypeError):
        return False
