"""Спільні фікстури тестів ЛР-4."""

import copy
import json
from pathlib import Path

import pytest

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
SAMPLE_PATH = DATA_DIR / "nvd_sample.json"
_SAMPLE = json.loads(SAMPLE_PATH.read_text(encoding="utf-8"))


@pytest.fixture(autouse=True)
def isolated_environment(monkeypatch):
    """Забороняє справжні запити Requests і прибирає ключ NVD."""
    monkeypatch.delenv("NVD_API_KEY", raising=False)
    monkeypatch.delattr("requests.sessions.Session.request")


@pytest.fixture
def sample_path():
    """Повертає шлях до синтетичної відповіді NVD."""
    return SAMPLE_PATH


@pytest.fixture
def payload():
    """Повертає нову глибоку копію синтетичної відповіді NVD."""
    return copy.deepcopy(_SAMPLE)


@pytest.fixture
def cve(payload):
    """Повертає об'єкт cve з копії синтетичної відповіді."""
    return payload["vulnerabilities"][0]["cve"]


@pytest.fixture
def cvss(cve):
    """Повертає cvssData першої оцінки v3.1 з копії відповіді."""
    return cve["metrics"]["cvssMetricV31"][0]["cvssData"]
