"""Celery-приложение и реестр задач Inspectra.

Импорт подмодулей регистрирует их задачи в ``app`` как при старте worker/beat,
так и при проверке реестра задач из тестов.
"""
from .app import app  # noqa: F401
from . import notification  # noqa: F401
from . import report_gen  # noqa: F401

__all__ = ["app", "notification", "report_gen"]
