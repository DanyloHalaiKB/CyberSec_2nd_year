"""Початкове заповнення бази з data/seed.json.

Запуск з кореня репозиторію: python -m labs.lab03.seed
Читає JSON, перевіряє дані моделями Pydantic і додає 3 категорії та
8 записів в одній транзакції. Повторний запуск на непорожній базі нічого
не змінює. Будь-яка помилка скасовує весь пакет.
"""

import json
import logging
import sys
from pathlib import Path

from pydantic import ValidationError

from labs.lab03.database import BASE_DIR, initialize_database
from labs.lab03.repository import (
    RepositoryError,
    get_counts,
    seed_database,
)
from labs.lab03.schemas import SeedData

logger = logging.getLogger("lab03.seed")

SEED_PATH = BASE_DIR / "data" / "seed.json"


class SeedError(Exception):
    """Початкові дані некоректні або їх не вдалося записати."""


def load_seed(path: Path = SEED_PATH) -> SeedData:
    """Читає seed.json і перевіряє його вміст; помилка - SeedError."""
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        raise SeedError(f"Файл початкових даних не знайдено: {path.name}")
    except (OSError, UnicodeDecodeError) as error:
        logger.error("Не вдалося прочитати %s: %s", path, error)
        raise SeedError("Файл початкових даних не вдалося прочитати.")
    except json.JSONDecodeError as error:
        raise SeedError(
            f"seed.json не є коректним JSON (рядок {error.lineno}, "
            f"позиція {error.colno})."
        )
    try:
        return SeedData.model_validate(raw)
    except ValidationError as error:
        first = error.errors()[0]
        place = ".".join(str(part) for part in first["loc"])
        raise SeedError(
            f"Некоректні початкові дані ({place}): {first['msg']}"
        ) from None


def run(path: Path = SEED_PATH) -> int:
    """Виконує заповнення й повертає код завершення (0 - успіх)."""
    try:
        data = load_seed(path)
        initialize_database()
        categories = [c.model_dump() for c in data.categories]
        records = [r.model_dump() for r in data.records]
        if not seed_database(categories, records):
            n_categories, n_records = get_counts()
            print(
                "База вже містить дані "
                f"(категорій: {n_categories}, записів: {n_records}). "
                "Початкове заповнення пропущено, дані не змінено."
            )
            return 0
    except SeedError as error:
        print(f"Помилка початкових даних: {error}")
        return 1
    except RepositoryError as error:
        print(f"Заповнення скасовано, жодних змін не збережено: {error}")
        return 1
    except Exception:
        logger.exception("Не вдалося виконати початкове заповнення")
        print("Заповнення скасовано через помилку бази даних (див. лог).")
        return 1
    print(
        "Початкове заповнення виконано в одній транзакції: "
        f"категорій - {len(categories)}, записів - {len(records)}."
    )
    return 0


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    sys.exit(run())
