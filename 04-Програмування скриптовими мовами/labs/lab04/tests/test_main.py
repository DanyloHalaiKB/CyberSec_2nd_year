"""Тести командного інтерфейсу main.py (інтеграція модулів, без мережі)."""

import json

import pytest

from labs.lab04 import api_client, main

CVE_ID = "CVE-2099-10001"


def fail_fetch(cve_id):
    """Двійник клієнта, який не можна викликати в локальному режимі."""
    raise AssertionError("локальний режим не має звертатися до мережі")


# локальний режим (--input)


def test_local_run_prints_report(monkeypatch, capsys, sample_path):
    """Запуск із файлом друкує один JSON-звіт і не викликає клієнт."""
    monkeypatch.setattr(main.api_client, "fetch_response", fail_fetch)

    code = main.main(["--cve", CVE_ID, "--input", str(sample_path)])
    out, err = capsys.readouterr()
    assert code == 0
    assert err == ""
    report = json.loads(out)
    assert report["cve_id"] == CVE_ID
    assert report["variant"] == 7
    assert report["observed"] == "HIGH"
    assert report["decision"] == "review"


def test_local_run_keeps_cyrillic(capsys, tmp_path, payload):
    """ensure_ascii=False: кирилиця в описі не екранується."""
    cve = payload["vulnerabilities"][0]["cve"]
    cve["descriptions"] = [{"lang": "en", "value": "Тест опису"}]
    path = tmp_path / "response.json"
    path.write_text(json.dumps(payload, ensure_ascii=False), "utf-8")

    assert main.main(["--cve", CVE_ID, "--input", str(path)]) == 0
    out = capsys.readouterr().out
    assert "Тест опису" in out
    assert "\\u" not in out


def test_local_not_found(capsys, tmp_path):
    """Порожній результат пошуку - код 0 і стан not_found."""
    path = tmp_path / "empty.json"
    path.write_text('{"vulnerabilities": []}', encoding="utf-8")

    assert main.main(["--cve", CVE_ID, "--input", str(path)]) == 0
    assert json.loads(capsys.readouterr().out)["decision"] == "not_found"


def test_invalid_json_file(capsys, tmp_path):
    """Некоректний JSON - код 1 і повідомлення в stderr."""
    path = tmp_path / "broken.json"
    path.write_text('{"vulnerabilities": [', encoding="utf-8")

    assert main.main(["--cve", CVE_ID, "--input", str(path)]) == 1
    out, err = capsys.readouterr()
    assert out == ""
    assert "JSON" in err
    assert "Traceback" not in err


def test_missing_file(capsys, tmp_path):
    """Відсутній файл - код 1 і повідомлення в stderr."""
    path = tmp_path / "missing.json"
    assert main.main(["--cve", CVE_ID, "--input", str(path)]) == 1
    out, err = capsys.readouterr()
    assert out == ""
    assert "не знайдено" in err


def test_broken_structure_in_file(capsys, tmp_path):
    """Файл з порушеною структурою даних - код 1."""
    path = tmp_path / "wrong.json"
    path.write_text('{"vulnerabilities": "none"}', encoding="utf-8")

    assert main.main(["--cve", CVE_ID, "--input", str(path)]) == 1
    assert "Помилка даних" in capsys.readouterr().err


# режим запиту до NVD (клієнт підмінено)


def test_network_mode_uses_client(monkeypatch, capsys, payload):
    """Без --input main отримує дані через api_client.fetch_response."""
    calls = []

    def fake_fetch(cve_id):
        calls.append(cve_id)
        return payload

    monkeypatch.setattr(main.api_client, "fetch_response", fake_fetch)
    assert main.main(["--cve", CVE_ID]) == 0
    assert calls == [CVE_ID]
    assert json.loads(capsys.readouterr().out)["decision"] == "review"


def test_network_error_exit_code(monkeypatch, capsys):
    """ApiError клієнта - код 1, пояснення в stderr, stdout порожній."""

    def fake_fetch(cve_id):
        raise api_client.ApiError("NVD повернув HTTP-помилку 503.")

    monkeypatch.setattr(main.api_client, "fetch_response", fake_fetch)
    assert main.main(["--cve", CVE_ID]) == 1
    out, err = capsys.readouterr()
    assert out == ""
    assert "503" in err


# аргументи та номер варіанта (код 2)


@pytest.mark.parametrize(
    "argv",
    [
        [],
        ["--cve", "cve-2099-10001"],
        ["--cve", "CVE-99-10001"],
        ["--cve", "CVE-2099-123"],
        ["--cve", "CVE-2099-10001x"],
        ["--cve", " CVE-2099-10001"],
    ],
)
def test_invalid_arguments(capsys, argv):
    """Неправильні аргументи - SystemExit(2) від argparse."""
    with pytest.raises(SystemExit) as caught:
        main.main(argv)
    assert caught.value.code == 2
    assert "usage" in capsys.readouterr().err


@pytest.mark.parametrize("variant", [0, 16, True, "7", 7.0, None])
def test_invalid_variant(monkeypatch, capsys, sample_path, variant):
    """Некоректний VARIANT_NUMBER - код 2 без читання даних."""
    monkeypatch.setattr(main, "VARIANT_NUMBER", variant)
    code = main.main(["--cve", CVE_ID, "--input", str(sample_path)])
    out, err = capsys.readouterr()
    assert code == 2
    assert out == ""
    assert "VARIANT_NUMBER" in err


def test_other_variant_from_monkeypatch(monkeypatch, capsys, sample_path):
    """Підміна варіанта на 8 змінює правило й рішення на other."""
    monkeypatch.setattr(main, "VARIANT_NUMBER", 8)
    assert main.main(["--cve", CVE_ID, "--input", str(sample_path)]) == 0
    report = json.loads(capsys.readouterr().out)
    assert report["rule"]["field"] == "scope"
    assert report["decision"] == "other"
