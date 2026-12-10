"""Консольна утиліта: запис NVD за ідентифікатором CVE і JSON-звіт.

Запуск з кореня репозиторію (команди і приклади - у README.md):
    локально:  python -m labs.lab04.main --cve CVE-... --input файл.json
    через NVD: python -m labs.lab04.main --cve CVE-2021-44228

Коди завершення: 0 - звіт сформовано; 1 - помилка отримання, читання
чи перевірки даних; 2 - неправильні аргументи або номер варіанта.
"""

import argparse
import json
import re
import sys
from collections.abc import Sequence
from pathlib import Path

from labs.lab04 import analysis, api_client
from shared.student import VARIANT_NUMBER

CVE_PATTERN = re.compile(r"CVE-[0-9]{4}-[0-9]{4,}")


class InputFileError(Exception):
    """Локальний файл відповіді не вдалося прочитати чи декодувати."""


def cve_id_type(value: str) -> str:
    """Перевіряє формат --cve (повний збіг, регістр має значення)."""
    if CVE_PATTERN.fullmatch(value) is None:
        raise argparse.ArgumentTypeError(
            "очікується ідентифікатор у форматі CVE-РРРР-NNNN"
        )
    return value


def build_parser() -> argparse.ArgumentParser:
    """Створює розбір аргументів командного рядка."""
    parser = argparse.ArgumentParser(
        prog="python -m labs.lab04.main",
        description="Перегляд запису NVD і перевірка правила варіанта.",
    )
    parser.add_argument(
        "--cve",
        required=True,
        type=cve_id_type,
        help="ідентифікатор, наприклад CVE-2021-44228",
    )
    parser.add_argument(
        "--input",
        type=Path,
        help="локальний JSON-файл відповіді NVD (без мережевого запиту)",
    )
    return parser


def load_response(path: Path) -> object:
    """Читає UTF-8 JSON-файл і повертає декодований об'єкт.

    Структуру не перевіряє. Помилка читання чи JSON - InputFileError.
    """
    try:
        text = Path(path).read_text(encoding="utf-8")
    except FileNotFoundError:
        raise InputFileError(f"Файл не знайдено: {path}") from None
    except (OSError, UnicodeDecodeError):
        raise InputFileError(f"Не вдалося прочитати файл: {path}") from None
    try:
        return json.loads(text)
    except json.JSONDecodeError as error:
        raise InputFileError(
            f"Файл {path} не є коректним JSON "
            f"(рядок {error.lineno}, позиція {error.colno})."
        ) from None


def main(argv: Sequence[str] | None = None) -> int:
    """Виконує утиліту й повертає код завершення.

    На успіху друкує в stdout один JSON-об'єкт звіту; пояснення помилок
    іде в stderr без трасування стека.
    """
    variant = VARIANT_NUMBER
    if not analysis.is_valid_variant(variant):
        print(
            "Помилка: VARIANT_NUMBER у shared/student.py має бути цілим "
            "числом від 1 до 15.",
            file=sys.stderr,
        )
        return 2

    # Помилка аргументів: argparse пише в stderr і піднімає SystemExit(2)
    args = build_parser().parse_args(argv)

    try:
        if args.input is not None:
            payload = load_response(args.input)
        else:
            payload = api_client.fetch_response(args.cve)
        record = analysis.extract_record(payload, args.cve)
        report = analysis.build_report(record, args.cve, variant)
    except InputFileError as error:
        print(f"Помилка читання відповіді: {error}", file=sys.stderr)
        return 1
    except api_client.ApiError as error:
        print(f"Помилка отримання даних: {error}", file=sys.stderr)
        return 1
    except analysis.DataError as error:
        print(f"Помилка даних NVD: {error}", file=sys.stderr)
        return 1

    print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
