"""Параметризовані SQL-запити до таблиць categories і records.

Модуль не залежить від FastAPI: очікувані помилки (запис не знайдено,
дублікат, непорожня категорія) описано власними винятками, які шар API
перетворює на HTTP-коди. Кожна операція сама відкриває та закриває
з'єднання; усі значення передаються в SQL лише параметрами (?).
"""

import sqlite3
from collections.abc import Sequence
from contextlib import closing
from typing import Any

from labs.lab03.database import get_connection

Row = dict[str, Any]

# Спільна основа читання запису: JOIN додає назву категорії.
RECORD_SELECT = (
    "SELECT r.id, r.code, r.title, r.category_id, "
    "c.name AS category_name, r.value, r.status "
    "FROM records AS r JOIN categories AS c ON c.id = r.category_id"
)
INSERT_RECORD = (
    "INSERT INTO records (code, title, category_id, value, status) "
    "VALUES (?, ?, ?, ?, ?)"
)


class RepositoryError(Exception):
    """Базовий виняток шару доступу до даних."""


class NotFoundError(RepositoryError):
    """Запис або категорію не знайдено."""


class CategoryNotFoundError(NotFoundError):
    """Потрібна категорія не існує."""

    def __init__(self, message: str = "Категорію не знайдено.") -> None:
        """Створює виняток зі стандартним повідомленням."""
        super().__init__(message)


class DuplicateError(RepositoryError):
    """Порушення унікальності (code запису або назва категорії)."""


class CategoryNotEmptyError(RepositoryError):
    """Категорія містить записи й не може бути видалена."""


class IntegrityViolationError(RepositoryError):
    """Порушення іншого обмеження бази даних."""


def _connect() -> sqlite3.Connection:
    """Відкриває з'єднання, яке повертає рядки як словники."""
    connection = get_connection()
    connection.row_factory = sqlite3.Row
    return connection


def _translate(
    error: sqlite3.IntegrityError, foreign_key: RepositoryError
) -> RepositoryError:
    """Перетворює IntegrityError на виняток без SQL-подробиць."""
    text = str(error)
    if "UNIQUE constraint failed: records.code" in text:
        return DuplicateError("Запис із таким code вже існує.")
    if "UNIQUE constraint failed: categories.name" in text:
        return DuplicateError("Категорія з такою назвою вже існує.")
    if "FOREIGN KEY constraint failed" in text:
        return foreign_key
    return IntegrityViolationError("Дані порушують обмеження бази даних.")


def _ensure_category(connection: sqlite3.Connection, category_id: int) -> None:
    """Перевіряє існування категорії; інакше CategoryNotFoundError."""
    found = connection.execute(
        "SELECT 1 FROM categories WHERE id = ?", (category_id,)
    ).fetchone()
    if found is None:
        raise CategoryNotFoundError("Категорію не знайдено.")


def _ensure_record(connection: sqlite3.Connection, record_id: int) -> None:
    """Перевіряє існування запису; інакше NotFoundError."""
    found = connection.execute(
        "SELECT 1 FROM records WHERE id = ?", (record_id,)
    ).fetchone()
    if found is None:
        raise NotFoundError("Запис не знайдено.")


def _fetch_record(connection: sqlite3.Connection, record_id: int) -> Row:
    """Читає запис разом із назвою категорії (JOIN)."""
    row = connection.execute(
        RECORD_SELECT + " WHERE r.id = ?", (record_id,)
    ).fetchone()
    if row is None:
        raise NotFoundError("Запис не знайдено.")
    return dict(row)


def _insert_record(connection: sqlite3.Connection, data: Row) -> int:
    """Додає один запис (без commit) і повертає його id."""
    cursor = connection.execute(
        INSERT_RECORD,
        (
            data["code"],
            data["title"],
            data["category_id"],
            data["value"],
            data["status"],
        ),
    )
    return int(cursor.lastrowid)


# ---------- категорії ----------


def create_category(name: str) -> Row:
    """Створює категорію; дублікат назви - DuplicateError."""
    with closing(_connect()) as connection:
        try:
            with connection:
                cursor = connection.execute(
                    "INSERT INTO categories (name) VALUES (?)", (name,)
                )
                return {"id": int(cursor.lastrowid), "name": name}
        except sqlite3.IntegrityError as error:
            raise _translate(error, CategoryNotFoundError()) from error


def list_categories() -> list[Row]:
    """Повертає всі категорії за зростанням id."""
    with closing(_connect()) as connection:
        rows = connection.execute(
            "SELECT id, name FROM categories ORDER BY id"
        ).fetchall()
        return [dict(row) for row in rows]


def delete_category(category_id: int) -> None:
    """Видаляє порожню категорію.

    Немає категорії - NotFoundError; є записи - CategoryNotEmptyError.
    """
    not_empty = CategoryNotEmptyError(
        "Категорія містить записи й не може бути видалена."
    )
    with closing(_connect()) as connection:
        try:
            with connection:
                found = connection.execute(
                    "SELECT 1 FROM categories WHERE id = ?", (category_id,)
                ).fetchone()
                if found is None:
                    raise NotFoundError("Категорію не знайдено.")
                used = connection.execute(
                    "SELECT COUNT(*) FROM records WHERE category_id = ?",
                    (category_id,),
                ).fetchone()[0]
                if used:
                    raise not_empty
                cursor = connection.execute(
                    "DELETE FROM categories WHERE id = ?", (category_id,)
                )
                if cursor.rowcount == 0:
                    raise NotFoundError("Категорію не знайдено.")
        except sqlite3.IntegrityError as error:
            raise _translate(error, not_empty) from error


# ---------- записи ----------


def create_record(data: Row) -> Row:
    """Створює запис; немає категорії - 404-помилка, дублікат - 409."""
    with closing(_connect()) as connection:
        try:
            with connection:
                _ensure_category(connection, data["category_id"])
                record_id = _insert_record(connection, data)
                return _fetch_record(connection, record_id)
        except sqlite3.IntegrityError as error:
            raise _translate(error, CategoryNotFoundError()) from error


def get_record(record_id: int) -> Row:
    """Повертає запис за id разом із category_name."""
    with closing(_connect()) as connection:
        return _fetch_record(connection, record_id)


def list_records(
    category_id: int | None = None,
    status: str | None = None,
    min_value: float | None = None,
    q: str | None = None,
    limit: int = 20,
    offset: int = 0,
) -> list[Row]:
    """Повертає записи з фільтрами (через AND) і поділом на сторінки.

    SQL-фрагменти умов взято з наперед визначених рядків, а всі значення
    передаються окремим списком параметрів. Порядок - за id.
    """
    conditions: list[str] = []
    params: list[Any] = []
    if category_id is not None:
        conditions.append("r.category_id = ?")
        params.append(category_id)
    if status is not None:
        conditions.append("r.status = ?")
        params.append(status)
    if min_value is not None:
        conditions.append("r.value >= ?")
        params.append(min_value)
    if q is not None:
        # instr: буквальний пошук підрядка з урахуванням регістру
        conditions.append("instr(r.title, ?) > 0")
        params.append(q)
    query = RECORD_SELECT
    if conditions:
        query += " WHERE " + " AND ".join(conditions)
    query += " ORDER BY r.id ASC LIMIT ? OFFSET ?"
    params.extend([limit, offset])
    with closing(_connect()) as connection:
        rows = connection.execute(query, params).fetchall()
        return [dict(row) for row in rows]


def replace_record(record_id: int, data: Row) -> Row:
    """Повністю замінює змінювані поля запису; id не змінюється."""
    with closing(_connect()) as connection:
        try:
            with connection:
                _ensure_record(connection, record_id)
                _ensure_category(connection, data["category_id"])
                cursor = connection.execute(
                    "UPDATE records SET code = ?, title = ?, "
                    "category_id = ?, value = ?, status = ? WHERE id = ?",
                    (
                        data["code"],
                        data["title"],
                        data["category_id"],
                        data["value"],
                        data["status"],
                        record_id,
                    ),
                )
                if cursor.rowcount == 0:
                    raise NotFoundError("Запис не знайдено.")
                return _fetch_record(connection, record_id)
        except sqlite3.IntegrityError as error:
            raise _translate(error, CategoryNotFoundError()) from error


def delete_record(record_id: int) -> None:
    """Видаляє запис; якщо id немає - NotFoundError."""
    with closing(_connect()) as connection:
        with connection:
            _ensure_record(connection, record_id)
            cursor = connection.execute(
                "DELETE FROM records WHERE id = ?", (record_id,)
            )
            if cursor.rowcount == 0:
                raise NotFoundError("Запис не знайдено.")


def create_records_bulk(items: Sequence[Row]) -> list[Row]:
    """Атомарно додає пакет записів в одній транзакції.

    Спершу перевіряються категорії, потім виконуються вставки; один
    commit() виконує контекстний менеджер після останнього елемента. Будь-яка
    помилка скасовує весь пакет (rollback у ``with connection``).
    """
    with closing(_connect()) as connection:
        try:
            with connection:
                for category_id in sorted({i["category_id"] for i in items}):
                    _ensure_category(connection, category_id)
                ids = [_insert_record(connection, item) for item in items]
                return [_fetch_record(connection, new_id) for new_id in ids]
        except sqlite3.IntegrityError as error:
            raise _translate(error, CategoryNotFoundError()) from error


# ---------- початкові дані ----------


def get_counts() -> tuple[int, int]:
    """Повертає кількість категорій і записів у базі."""
    with closing(_connect()) as connection:
        categories = connection.execute(
            "SELECT COUNT(*) FROM categories"
        ).fetchone()[0]
        records = connection.execute(
            "SELECT COUNT(*) FROM records"
        ).fetchone()[0]
        return categories, records


def seed_database(categories: Sequence[Row], records: Sequence[Row]) -> bool:
    """Заповнює порожню базу в одній транзакції.

    Повертає False, якщо база вже містить дані (нічого не змінюється).
    Категорії вставляються з id із JSON, id записів створює база.
    """
    with closing(_connect()) as connection:
        try:
            with connection:
                existing_categories = connection.execute(
                    "SELECT COUNT(*) FROM categories"
                ).fetchone()[0]
                existing_records = connection.execute(
                    "SELECT COUNT(*) FROM records"
                ).fetchone()[0]
                if existing_categories or existing_records:
                    return False
                connection.executemany(
                    "INSERT INTO categories (id, name) VALUES (?, ?)",
                    [(c["id"], c["name"]) for c in categories],
                )
                for record in records:
                    _insert_record(connection, record)
                return True
        except sqlite3.IntegrityError as error:
            raise _translate(error, CategoryNotFoundError()) from error
