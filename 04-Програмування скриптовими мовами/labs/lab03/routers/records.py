"""Маршрути ресурсу /records."""

from typing import Annotated

from fastapi import APIRouter, Body, Path, Query

from labs.lab03 import config, repository
from labs.lab03.routers import http_error
from labs.lab03.schemas import (
    ErrorRead,
    RecordCreate,
    RecordRead,
    RecordReplace,
)

router = APIRouter(prefix="/records", tags=["records"])

NOT_FOUND = {"model": ErrorRead, "description": "Запис не знайдено."}
CATEGORY_NOT_FOUND = {
    "model": ErrorRead,
    "description": "Запис або вказана категорія не існує.",
}
DUPLICATE = {"model": ErrorRead, "description": "Такий code вже існує."}

RecordId = Annotated[
    int, Path(gt=0, description="Ідентифікатор запису (> 0).")
]


@router.get(
    "",
    response_model=list[RecordRead],
    summary="Список записів із фільтрами",
    description=(
        "Фільтри поєднуються через AND; результат відсортовано за id. "
        "Для неіснуючої категорії чи збігів повертається порожній список."
    ),
    operation_id="list_records",
)
def list_records(
    category_id: Annotated[
        int | None,
        Query(gt=0, description="Лише записи цієї категорії (> 0)."),
    ] = None,
    status: Annotated[
        config.Status | None,
        Query(description="Лише записи з цим статусом."),
    ] = None,
    min_value: Annotated[
        float | None,
        Query(
            ge=config.VALUE_MIN,
            le=config.VALUE_MAX,
            allow_inf_nan=False,
            description="Лише записи з value >= min_value (хвилини).",
        ),
    ] = None,
    q: Annotated[
        str | None,
        Query(
            min_length=config.SEARCH_MIN,
            max_length=config.SEARCH_MAX,
            description=(
                "Буквальний підрядок у title з урахуванням регістру."
            ),
        ),
    ] = None,
    limit: Annotated[
        int,
        Query(
            ge=1,
            le=config.MAX_LIMIT,
            description="Максимальна кількість записів (1-100).",
        ),
    ] = config.DEFAULT_LIMIT,
    offset: Annotated[
        int, Query(ge=0, description="Скільки записів пропустити (>= 0).")
    ] = 0,
) -> list[dict]:
    """Повертає список записів."""
    return repository.list_records(
        category_id=category_id,
        status=status,
        min_value=min_value,
        q=q,
        limit=limit,
        offset=offset,
    )


@router.post(
    "/bulk",
    response_model=list[RecordRead],
    status_code=201,
    summary="Пакетне створення записів",
    description=(
        "Приймає JSON-масив із 1-100 записів і зберігає їх атомарно: "
        "якщо будь-який елемент некоректний, не зберігається жоден."
    ),
    operation_id="create_records_bulk",
    responses={404: CATEGORY_NOT_FOUND, 409: DUPLICATE},
)
def create_records_bulk(
    body: Annotated[
        list[RecordCreate],
        Body(min_length=config.BATCH_MIN, max_length=config.BATCH_MAX),
    ],
) -> list[dict]:
    """Створює пакет записів в одній транзакції."""
    try:
        return repository.create_records_bulk(
            [item.model_dump() for item in body]
        )
    except repository.RepositoryError as error:
        raise http_error(error) from error


@router.post(
    "",
    response_model=RecordRead,
    status_code=201,
    summary="Створити запис",
    description="Створює запис; id надає база даних.",
    operation_id="create_record",
    responses={404: CATEGORY_NOT_FOUND, 409: DUPLICATE},
)
def create_record(body: RecordCreate) -> dict:
    """Створює запис."""
    try:
        return repository.create_record(body.model_dump())
    except repository.RepositoryError as error:
        raise http_error(error) from error


@router.get(
    "/{record_id}",
    response_model=RecordRead,
    summary="Отримати запис",
    operation_id="get_record",
    responses={404: NOT_FOUND},
)
def get_record(record_id: RecordId) -> dict:
    """Повертає запис за id."""
    try:
        return repository.get_record(record_id)
    except repository.RepositoryError as error:
        raise http_error(error) from error


@router.put(
    "/{record_id}",
    response_model=RecordRead,
    summary="Замінити змінювані поля запису",
    description="Потрібні всі п'ять полів; id не змінюється.",
    operation_id="replace_record",
    responses={404: CATEGORY_NOT_FOUND, 409: DUPLICATE},
)
def replace_record(record_id: RecordId, body: RecordReplace) -> dict:
    """Повністю замінює змінювані поля запису."""
    try:
        return repository.replace_record(record_id, body.model_dump())
    except repository.RepositoryError as error:
        raise http_error(error) from error


@router.delete(
    "/{record_id}",
    status_code=204,
    summary="Видалити запис",
    operation_id="delete_record",
    responses={404: NOT_FOUND},
)
def delete_record(record_id: RecordId) -> None:
    """Видаляє запис."""
    try:
        repository.delete_record(record_id)
    except repository.RepositoryError as error:
        raise http_error(error) from error
