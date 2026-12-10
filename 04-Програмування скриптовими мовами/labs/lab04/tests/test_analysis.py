"""Модульні тести analysis.py: перевірка даних і правило варіанта 7."""

import copy

import pytest

from labs.lab04.analysis import build_report, extract_record

SAMPLE_ID = "CVE-2099-10001"


def decide(payload, variant=7):
    """Проганяє payload через extract_record і build_report."""
    record = extract_record(payload, SAMPLE_ID)
    return build_report(record, SAMPLE_ID, variant)


#  правило варіанта 7: score >= 7.0 і availabilityImpact=HIGH


@pytest.mark.parametrize(
    "score, expected",
    [(6.9, "other"), (7.0, "review"), (7.1, "review")],
)
def test_threshold_boundary(payload, cvss, score, expected):
    """Оцінка нижче порогу, рівно на порозі й вище за нього."""
    cvss["baseScore"] = score
    assert decide(payload)["decision"] == expected


@pytest.mark.parametrize("impact", ["NONE", "LOW"])
def test_other_impact_with_high_score(payload, cvss, impact):
    """Висока оцінка, але availabilityImpact не HIGH - other."""
    cvss["availabilityImpact"] = impact
    report = decide(payload)
    assert report["score"] == 9.8
    assert report["observed"] == impact
    assert report["decision"] == "other"


def test_sample_report_for_variant_7(payload):
    """Синтетична відповідь дає повний звіт зі станом review."""
    assert decide(payload) == {
        "cve_id": "CVE-2099-10001",
        "variant": 7,
        "description": "Synthetic vulnerability for offline API testing.",
        "vuln_status": "Analyzed",
        "cvss_version": "3.1",
        "score": 9.8,
        "score_source": "nvd@nist.gov",
        "vector": "CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H",
        "rule": {
            "threshold": 7.0,
            "field": "availabilityImpact",
            "expected": "HIGH",
        },
        "observed": "HIGH",
        "decision": "review",
    }


@pytest.mark.parametrize(
    "variant, expected",
    [(number, "review") for number in range(1, 8)]
    + [(number, "other") for number in range(8, 16)],
)
def test_sample_decision_for_all_variants(payload, variant, expected):
    """За методичкою зразок дає review для 1-7 і other для 8-15."""
    assert decide(payload, variant)["decision"] == expected


# not_found, rejected, insufficient_data


def test_not_found(payload):
    """Порожній vulnerabilities - not_found, поля даних null."""
    payload["vulnerabilities"] = []
    report = decide(payload)
    assert report["decision"] == "not_found"
    assert report["cve_id"] == SAMPLE_ID
    assert report["variant"] == 7
    assert report["rule"]["field"] == "availabilityImpact"
    for key in ("description", "vuln_status", "score", "observed"):
        assert report[key] is None


def test_rejected_ignores_high_score(payload, cve):
    """Rejected дає rejected навіть за високої оцінки."""
    cve["vulnStatus"] = "Rejected"
    report = decide(payload)
    assert report["decision"] == "rejected"
    assert report["vuln_status"] == "Rejected"
    assert report["description"] is not None
    assert report["score"] is None
    assert report["observed"] is None


def test_rejected_does_not_analyse_broken_metrics(payload, cve):
    """Для Rejected оцінки не аналізуються, навіть зламані."""
    cve["vulnStatus"] = "Rejected"
    cve["metrics"] = "зламано"
    assert decide(payload)["decision"] == "rejected"


def test_missing_status(payload, cve):
    """Відсутній vulnStatus - insufficient_data без аналізу оцінок."""
    del cve["vulnStatus"]
    report = decide(payload)
    assert report["decision"] == "insufficient_data"
    assert report["vuln_status"] is None
    assert report["score"] is None


@pytest.mark.parametrize(
    "change",
    ["no_metrics", "no_v31", "empty_v31"],
)
def test_missing_cvss_v31(payload, cve, change):
    """Analyzed без оцінки v3.1 - insufficient_data, не нуль."""
    if change == "no_metrics":
        del cve["metrics"]
    elif change == "no_v31":
        cve["metrics"] = {"cvssMetricV2": []}
    else:
        cve["metrics"]["cvssMetricV31"] = []
    report = decide(payload)
    assert report["decision"] == "insufficient_data"
    assert report["score"] is None


def test_missing_variant_field(payload, cvss):
    """Немає availabilityImpact - insufficient_data, observed null."""
    del cvss["availabilityImpact"]
    report = decide(payload)
    assert report["decision"] == "insufficient_data"
    assert report["score"] == 9.8
    assert report["observed"] is None


# помилки даних (ValueError)


@pytest.mark.parametrize("value", [None, "MEDIUM", "high", 1])
def test_invalid_variant_field(payload, cvss, value):
    """Значення null чи недопустиме значення поля варіанта - помилка."""
    cvss["availabilityImpact"] = value
    with pytest.raises(ValueError):
        decide(payload)


@pytest.mark.parametrize(
    "score",
    ["9.8", True, None, -0.1, 10.1, float("nan"), float("inf")],
)
def test_invalid_base_score(payload, cvss, score):
    """Поле baseScore - лише скінченне число 0-10, не рядок і не bool."""
    cvss["baseScore"] = score
    with pytest.raises(ValueError):
        decide(payload)


def test_missing_base_score(payload, cvss):
    """Наявна оцінка без baseScore - помилка, а не брак даних."""
    del cvss["baseScore"]
    with pytest.raises(ValueError):
        decide(payload)


@pytest.mark.parametrize(
    "path, value",
    [
        (("vulnStatus",), ""),
        (("metrics",), None),
        (("metrics", "cvssMetricV31"), None),
        (("metrics", "cvssMetricV31"), [1]),
        (("descriptions",), "text"),
        (("id",), "CVE-2099-99999"),
    ],
)
def test_broken_structure(payload, cve, path, value):
    """Неправильний тип чи значення наявного поля - ValueError."""
    target = cve
    for key in path[:-1]:
        target = target[key]
    target[path[-1]] = value
    with pytest.raises(ValueError):
        decide(payload)


@pytest.mark.parametrize(
    "bad_payload",
    [[], {}, {"vulnerabilities": None}, {"vulnerabilities": [1]}],
)
def test_invalid_top_level(bad_payload):
    """Відповідь без правильного списку vulnerabilities - ValueError."""
    with pytest.raises(ValueError):
        extract_record(bad_payload, SAMPLE_ID)


def test_two_vulnerabilities_is_error(payload):
    """Для точного cveId більше одного запису - ValueError."""
    payload["vulnerabilities"].append(payload["vulnerabilities"][0])
    with pytest.raises(ValueError):
        decide(payload)


def test_wrong_cvss_version(payload, cvss):
    """cvssData.version, відмінна від "3.1", - ValueError."""
    cvss["version"] = "3.0"
    with pytest.raises(ValueError):
        decide(payload)


def test_invalid_variant_number(payload):
    """build_report відхиляє номер варіанта поза 1-15 і bool."""
    record = extract_record(payload, SAMPLE_ID)
    for variant in (0, 16, True, 7.0):
        with pytest.raises(ValueError):
            build_report(record, SAMPLE_ID, variant)


# вибір оцінки й опису


def make_metric(score, impact, metric_type, source):
    """Створює елемент cvssMetricV31 із заданими значеннями."""
    return {
        "source": source,
        "type": metric_type,
        "cvssData": {
            "version": "3.1",
            "baseScore": score,
            "availabilityImpact": impact,
        },
    }


def test_primary_wins_over_earlier_secondary(payload, cve):
    """Primary має пріоритет над попередньою Secondary."""
    cve["metrics"]["cvssMetricV31"] = [
        make_metric(9.0, "LOW", "Secondary", "vendor@example.com"),
        make_metric(7.5, "HIGH", "Primary", "nvd@nist.gov"),
    ]
    report = decide(payload)
    assert report["score"] == 7.5
    assert report["score_source"] == "nvd@nist.gov"
    assert report["decision"] == "review"


def test_first_metric_without_primary(payload, cve):
    """Без Primary вибирається перша оцінка списку."""
    cve["metrics"]["cvssMetricV31"] = [
        make_metric(5.0, "HIGH", "Secondary", "first@example.com"),
        make_metric(9.0, "HIGH", "Secondary", "second@example.com"),
    ]
    report = decide(payload)
    assert report["score"] == 5.0
    assert report["score_source"] == "first@example.com"
    assert report["decision"] == "other"


def test_optional_fields_missing(payload, cve, cvss):
    """Відсутні version, vectorString і source стають null."""
    del cvss["version"], cvss["vectorString"]
    del cve["metrics"]["cvssMetricV31"][0]["source"]
    report = decide(payload)
    assert report["cvss_version"] is None
    assert report["vector"] is None
    assert report["score_source"] is None
    assert report["decision"] == "review"


def test_description_first_non_empty_english(payload, cve):
    """Вибирається перший непорожній опис англійською."""
    cve["descriptions"] = [
        {"lang": "es", "value": "Descripción"},
        {"lang": "en", "value": "   "},
        {"lang": "en", "value": "First English text."},
        {"lang": "en", "value": "Second English text."},
    ]
    assert decide(payload)["description"] == "First English text."


def test_description_absent(payload, cve):
    """Без англійського опису description дорівнює null."""
    cve["descriptions"] = [{"lang": "uk", "value": "Опис"}]
    assert decide(payload)["description"] is None


def test_payload_is_not_modified(payload):
    """Аналіз не змінює отриманий payload."""
    before = copy.deepcopy(payload)
    decide(payload)
    assert payload == before
