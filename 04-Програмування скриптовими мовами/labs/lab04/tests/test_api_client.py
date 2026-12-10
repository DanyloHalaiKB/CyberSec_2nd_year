"""Тести api_client.py: заголовки та HTTP-запит з підміною requests.get."""

from unittest.mock import Mock

import pytest
import requests

from labs.lab04 import api_client

URL = "https://services.nvd.nist.gov/rest/json/cves/2.0"
CVE_ID = "CVE-2099-10001"
FAKE_KEY = "fake-test-key-123"


def make_response(status_code=200, payload=None):
    """Створює двійник успішної відповіді requests.Response."""
    response = Mock(spec=requests.Response)
    response.status_code = status_code
    response.headers = {"Content-Type": "application/json; charset=utf-8"}
    response.json.return_value = payload
    return response


def patch_get(monkeypatch, **kwargs):
    """Підміняє requests.get у модулі клієнта й повертає двійник."""
    fake_get = Mock(**kwargs)
    monkeypatch.setattr(api_client.requests, "get", fake_get)
    return fake_get


# build_headers


def test_headers_without_key():
    """Без NVD_API_KEY - лише Accept."""
    assert api_client.build_headers() == {"Accept": "application/json"}


def test_headers_with_key(monkeypatch):
    """Непорожній ключ очищається від пробілів і йде в apiKey."""
    monkeypatch.setenv("NVD_API_KEY", f"  {FAKE_KEY}  ")
    assert api_client.build_headers() == {
        "Accept": "application/json",
        "apiKey": FAKE_KEY,
    }


@pytest.mark.parametrize("value", ["", "   "])
def test_headers_with_blank_key(monkeypatch, value):
    """Порожній ключ або самі пробіли означають запуск без ключа."""
    monkeypatch.setenv("NVD_API_KEY", value)
    assert api_client.build_headers() == {"Accept": "application/json"}


# fetch_response: успіх


def test_fetch_uses_expected_request(monkeypatch):
    """Один GET з cveId, заголовками, таймаутом і без перенаправлень."""
    payload = {"startIndex": 0, "totalResults": 0, "vulnerabilities": []}
    response = make_response(payload=payload)
    fake_get = patch_get(monkeypatch, return_value=response)

    assert api_client.fetch_response(CVE_ID) == payload
    fake_get.assert_called_once_with(
        URL,
        params={"cveId": CVE_ID},
        headers={"Accept": "application/json"},
        timeout=(3.05, 10),
        allow_redirects=False,
    )
    response.raise_for_status.assert_called_once_with()


def test_fetch_sends_key_in_header_not_url(monkeypatch):
    """Ключ передається заголовком apiKey, а не параметром URL."""
    monkeypatch.setenv("NVD_API_KEY", FAKE_KEY)
    fake_get = patch_get(monkeypatch, return_value=make_response(payload={}))

    api_client.fetch_response(CVE_ID)
    kwargs = fake_get.call_args.kwargs
    assert kwargs["headers"]["apiKey"] == FAKE_KEY
    assert kwargs["params"] == {"cveId": CVE_ID}


# fetch_response: помилки


@pytest.mark.parametrize(
    "error, message",
    [
        (requests.exceptions.ConnectTimeout(), "таймауту"),
        (requests.exceptions.ReadTimeout(), "таймауту"),
        (requests.exceptions.ConnectionError(), "з'єднатися"),
        (requests.exceptions.TooManyRedirects(), "HTTP-запит"),
    ],
)
def test_fetch_network_errors(monkeypatch, error, message):
    """Мережеві винятки Requests стають ApiError."""
    monkeypatch.setenv("NVD_API_KEY", FAKE_KEY)
    patch_get(monkeypatch, side_effect=error)
    with pytest.raises(api_client.ApiError) as caught:
        api_client.fetch_response(CVE_ID)
    assert message in str(caught.value)
    assert FAKE_KEY not in str(caught.value)


@pytest.mark.parametrize("status", [403, 404, 500, 503])
def test_fetch_http_error(monkeypatch, status):
    """raise_for_status з HTTPError дає ApiError з кодом статусу."""
    response = make_response(status_code=status)
    response.raise_for_status.side_effect = requests.exceptions.HTTPError(
        response=response
    )
    patch_get(monkeypatch, return_value=response)
    with pytest.raises(api_client.ApiError) as caught:
        api_client.fetch_response(CVE_ID)
    assert str(status) in str(caught.value)
    response.json.assert_not_called()


@pytest.mark.parametrize("status", [204, 301, 302])
def test_fetch_unexpected_status(monkeypatch, status):
    """Статус без HTTPError, але не 200 - ApiError, тіло не читається."""
    response = make_response(status_code=status)
    patch_get(monkeypatch, return_value=response)
    with pytest.raises(api_client.ApiError) as caught:
        api_client.fetch_response(CVE_ID)
    assert str(status) in str(caught.value)
    response.json.assert_not_called()


def test_fetch_invalid_json(monkeypatch):
    """Неправильний JSON у тілі - ApiError."""
    response = make_response()
    response.json.side_effect = requests.exceptions.JSONDecodeError(
        "Invalid JSON", "{", 1
    )
    patch_get(monkeypatch, return_value=response)
    with pytest.raises(api_client.ApiError, match="JSON"):
        api_client.fetch_response(CVE_ID)


def test_real_network_is_blocked():
    """Фікстура isolated_environment не пускає справжні запити."""
    with pytest.raises(AttributeError):
        requests.get(URL, timeout=1)
