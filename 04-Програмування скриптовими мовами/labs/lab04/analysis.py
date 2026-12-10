"""Перевірка відповіді NVD і застосування правила варіанта.

Функції працюють лише з переданими аргументами: не читають файлів і
змінних середовища, не виконують HTTP-запитів, нічого не друкують і не
змінюють отриманий payload. Порушення контракту даних - DataError
(підклас ValueError).
"""

import math

# Правила варіантів: номер -> (поріг T, поле cvssData, очікуване значення)
RULES: dict[int, tuple[float, str, str]] = {
    1: (7.0, "attackVector", "NETWORK"),
    2: (8.0, "attackComplexity", "LOW"),
    3: (7.0, "privilegesRequired", "NONE"),
    4: (8.0, "userInteraction", "NONE"),
    5: (7.0, "confidentialityImpact", "HIGH"),
    6: (7.0, "integrityImpact", "HIGH"),
    7: (7.0, "availabilityImpact", "HIGH"),
    8: (9.0, "scope", "CHANGED"),
    9: (5.0, "attackVector", "LOCAL"),
    10: (6.0, "privilegesRequired", "LOW"),
    11: (6.0, "userInteraction", "REQUIRED"),
    12: (6.0, "confidentialityImpact", "LOW"),
    13: (6.0, "integrityImpact", "LOW"),
    14: (6.0, "availabilityImpact", "LOW"),
    15: (8.0, "attackComplexity", "HIGH"),
}

# Допустимі значення полів cvssData (CVSS v3.1)
IMPACT = ("NONE", "LOW", "HIGH")
ALLOWED_VALUES: dict[str, tuple[str, ...]] = {
    "attackVector": ("NETWORK", "ADJACENT_NETWORK", "LOCAL", "PHYSICAL"),
    "attackComplexity": ("LOW", "HIGH"),
    "privilegesRequired": IMPACT,
    "userInteraction": ("NONE", "REQUIRED"),
    "scope": ("UNCHANGED", "CHANGED"),
    "confidentialityImpact": IMPACT,
    "integrityImpact": IMPACT,
    "availabilityImpact": IMPACT,
}

REPORT_KEYS = (
    "cve_id",
    "variant",
    "description",
    "vuln_status",
    "cvss_version",
    "score",
    "score_source",
    "vector",
    "rule",
    "observed",
    "decision",
)


class DataError(ValueError):
    """Дані NVD або внутрішній запис порушують очікувану структуру."""


def is_valid_variant(variant: object) -> bool:
    """Перевіряє номер варіанта: ціле число 1-15, але не bool."""
    return (
        isinstance(variant, int)
        and not isinstance(variant, bool)
        and variant in RULES
    )


def _optional_text(container: dict, key: str, where: str) -> str | None:
    """Повертає рядок за ключем або None, якщо ключа немає.

    Наявне значення має бути непорожнім рядком; інакше DataError.
    """
    if key not in container:
        return None
    value = container[key]
    if not isinstance(value, str) or not value.strip():
        raise DataError(f"{where}.{key} має бути непорожнім рядком.")
    return value


def _check_score(value: object) -> float:
    """Перевіряє baseScore: скінченне число 0-10, не bool."""
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise DataError("baseScore має бути числом.")
    if not math.isfinite(value) or not 0 <= value <= 10:
        raise DataError("baseScore має бути скінченним числом від 0 до 10.")
    return float(value)


def _pick_description(cve: dict) -> str | None:
    """Повертає перший непорожній англійський опис або None."""
    if "descriptions" not in cve:
        return None
    descriptions = cve["descriptions"]
    if not isinstance(descriptions, list):
        raise DataError("cve.descriptions має бути списком.")
    chosen = None
    for item in descriptions:
        if not isinstance(item, dict):
            raise DataError("Елементи cve.descriptions мають бути об'єктами.")
        lang, value = item.get("lang"), item.get("value")
        if not isinstance(lang, str) or not isinstance(value, str):
            raise DataError("Опис має містити рядки lang і value.")
        if chosen is None and lang == "en" and value.strip():
            chosen = value
    return chosen


def _pick_metric(cve: dict) -> dict | None:
    """Вибирає оцінку CVSS v3.1: перша Primary, інакше перша в списку.

    Повертає None, якщо metrics чи cvssMetricV31 відсутні або список
    порожній. Неправильні типи - DataError.
    """
    if "metrics" not in cve:
        return None
    metrics = cve["metrics"]
    if not isinstance(metrics, dict):
        raise DataError("cve.metrics має бути об'єктом.")
    if "cvssMetricV31" not in metrics:
        return None
    entries = metrics["cvssMetricV31"]
    if not isinstance(entries, list):
        raise DataError("metrics.cvssMetricV31 має бути списком.")
    if not entries:
        return None
    if not all(isinstance(entry, dict) for entry in entries):
        raise DataError("Елементи cvssMetricV31 мають бути об'єктами.")
    for entry in entries:
        if entry.get("type") == "Primary":
            return entry
    return entries[0]


def _read_metric(entry: dict) -> dict:
    """Перевіряє вибрану оцінку й повертає її у внутрішньому форматі."""
    cvss_data = entry.get("cvssData")
    if not isinstance(cvss_data, dict):
        raise DataError("cvssData вибраної оцінки має бути об'єктом.")
    if "baseScore" not in cvss_data:
        raise DataError("У cvssData вибраної оцінки немає baseScore.")
    score = _check_score(cvss_data["baseScore"])
    version = _optional_text(cvss_data, "version", "cvssData")
    if version is not None and version != "3.1":
        raise DataError('cvssData.version має дорівнювати "3.1".')
    return {
        "score": score,
        "version": version,
        "vector": _optional_text(cvss_data, "vectorString", "cvssData"),
        "source": _optional_text(entry, "source", "cvssMetricV31"),
        # Копія, щоб подальша робота не змінювала payload
        "cvss_data": dict(cvss_data),
    }


def extract_record(payload: object, cve_id: str) -> dict | None:
    """Перевіряє відповідь NVD і повертає внутрішній запис або None.

    None означає, що запис не знайдено (порожній vulnerabilities).
    Формат внутрішнього запису:

        {
            "status": str | None,       # vulnStatus
            "description": str | None,  # перший непорожній опис "en"
            "metric": None | {          # вибрана оцінка CVSS v3.1
                "score": float,         # baseScore, 0-10
                "version": str | None,  # завжди "3.1", якщо задано
                "vector": str | None,   # vectorString
                "source": str | None,   # джерело оцінки
                "cvss_data": dict,      # копія cvssData для правила
            },
        }

    metric дорівнює None для статусу Rejected, для відсутнього статусу
    (оцінки тоді не аналізуються) і коли оцінки v3.1 немає.
    """
    if not isinstance(payload, dict):
        raise DataError("Відповідь має бути JSON-об'єктом.")
    vulnerabilities = payload.get("vulnerabilities")
    if not isinstance(vulnerabilities, list):
        raise DataError("vulnerabilities має бути списком.")
    if not vulnerabilities:
        return None
    if len(vulnerabilities) > 1:
        raise DataError("Для одного cveId очікується не більше одного запису.")
    item = vulnerabilities[0]
    if not isinstance(item, dict) or not isinstance(item.get("cve"), dict):
        raise DataError("Елемент vulnerabilities має містити об'єкт cve.")
    cve = item["cve"]
    if cve.get("id") != cve_id:
        raise DataError("cve.id не збігається із запитаним ідентифікатором.")

    status = _optional_text(cve, "vulnStatus", "cve")
    description = _pick_description(cve)
    metric = None
    if status is not None and status != "Rejected":
        entry = _pick_metric(cve)
        if entry is not None:
            metric = _read_metric(entry)
    return {"status": status, "description": description, "metric": metric}


def build_report(record: dict | None, cve_id: str, variant: int) -> dict:
    """Застосовує правило варіанта й повертає словник звіту.

    Стани перевіряються по черзі: not_found, rejected,
    insufficient_data, review, other. Поле варіанта з null або
    недопустимим значенням - DataError.
    """
    if not is_valid_variant(variant):
        raise DataError("Номер варіанта має бути цілим числом від 1 до 15.")
    threshold, field, expected = RULES[variant]
    report: dict = dict.fromkeys(REPORT_KEYS)
    report["cve_id"] = cve_id
    report["variant"] = variant
    report["rule"] = {
        "threshold": threshold,
        "field": field,
        "expected": expected,
    }

    if record is None:
        report["decision"] = "not_found"
        return report

    report["description"] = record["description"]
    report["vuln_status"] = record["status"]
    if record["status"] == "Rejected":
        report["decision"] = "rejected"
        return report
    metric = record["metric"]
    if record["status"] is None or metric is None:
        report["decision"] = "insufficient_data"
        return report

    report["cvss_version"] = metric["version"]
    report["score"] = metric["score"]
    report["score_source"] = metric["source"]
    report["vector"] = metric["vector"]

    cvss_data = metric["cvss_data"]
    if field not in cvss_data:
        report["decision"] = "insufficient_data"
        return report
    observed = cvss_data[field]
    if observed not in ALLOWED_VALUES[field]:
        raise DataError(f"cvssData.{field} має недопустиме значення.")
    report["observed"] = observed

    matches = metric["score"] >= threshold and observed == expected
    report["decision"] = "review" if matches else "other"
    return report
