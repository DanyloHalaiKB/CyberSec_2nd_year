"""Клієнт NVD CVE API 2.0: заголовки та один GET-запит.

Модуль лише отримує дані. Зміст відповіді перевіряє analysis.py.
Імпорт модуля не читає змінних середовища й не виконує запитів.
"""

import os

import requests

NVD_URL = "https://services.nvd.nist.gov/rest/json/cves/2.0"
# час на встановлення з'єднання, час очікування між порціями даних
TIMEOUT = (3.05, 10)
API_KEY_ENV = "NVD_API_KEY"


class ApiError(Exception):
    """Не вдалося отримати придатну відповідь від NVD.

    Повідомлення не містить ключа, заголовків, тексту мережевого
    винятку чи тіла помилкової відповіді.
    """


def build_headers() -> dict[str, str]:
    """Формує заголовки запиту до NVD.

    Завжди додає Accept: application/json. Ключ береться зі змінної
    середовища NVD_API_KEY у момент виклику; якщо він непорожній після
    обрізання пробілів, додається заголовок apiKey.
    """
    headers = {"Accept": "application/json"}
    key = (os.getenv(API_KEY_ENV) or "").strip()
    if key:
        headers["apiKey"] = key
    return headers


def fetch_response(cve_id: str) -> object:
    """Виконує один GET-запит до NVD і повертає декодований JSON.

    Ідентифікатор передається параметром cveId, перенаправлення
    вимкнено, перевірка TLS-сертифіката лишається ввімкненою.
    Будь-яка мережева, HTTP- або JSON-помилка стає ApiError.
    Структуру даних ця функція не перевіряє.
    """
    try:
        response = requests.get(
            NVD_URL,
            params={"cveId": cve_id},
            headers=build_headers(),
            timeout=TIMEOUT,
            allow_redirects=False,
        )
        response.raise_for_status()
        if response.status_code != 200:
            raise ApiError(
                f"Неочікуваний статус відповіді NVD: {response.status_code}."
            )
        return response.json()

    except requests.exceptions.Timeout:
        raise ApiError("NVD не відповів у межах таймауту.") from None
    except requests.exceptions.ConnectionError:
        raise ApiError("Не вдалося з'єднатися з NVD.") from None
    except requests.exceptions.HTTPError as error:
        status = getattr(error.response, "status_code", None)
        raise ApiError(f"NVD повернув HTTP-помилку {status}.") from None
    except requests.exceptions.JSONDecodeError:
        raise ApiError("Відповідь NVD не є коректним JSON.") from None
    except requests.exceptions.RequestException:
        raise ApiError("Не вдалося виконати HTTP-запит до NVD.") from None
