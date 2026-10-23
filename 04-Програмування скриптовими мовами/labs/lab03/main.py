"""FastAPI-застосунок ЛР №3: облік часу реагування на інциденти.

Запуск з кореня репозиторію (після python -m labs.lab03.seed):
    uvicorn labs.lab03.main:app --reload --host 127.0.0.1 --port 8000
Документація: http://127.0.0.1:8000/docs
"""

import logging
import sqlite3
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from labs.lab03 import config
from labs.lab03.database import initialize_database
from labs.lab03.routers import categories, records
from labs.lab03.schemas import PingRead, StudentRead
from shared.student import GROUP_NAME, STUDENT_NAME, VARIANT_NUMBER

logger = logging.getLogger("lab03.api")


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    """Створює відсутні таблиці під час запуску (дані не змінює)."""
    initialize_database()
    yield


app = FastAPI(
    title=f"{config.DOMAIN_TITLE} (ЛР №3, варіант {VARIANT_NUMBER})",
    description=config.DOMAIN_DESCRIPTION
    + f" Одиниця вимірювання: **{config.UNIT}**.",
    version="1.0.0",
    lifespan=lifespan,
    openapi_tags=[
        {"name": "service", "description": "Службові маршрути."},
        {"name": "categories", "description": "Типи інцидентів."},
        {"name": "records", "description": "Вимірювання часу реагування."},
    ],
)
app.include_router(categories.router)
app.include_router(records.router)


@app.get(
    "/ping",
    response_model=PingRead,
    tags=["service"],
    summary="Перевірка доступності API",
    operation_id="ping",
)
def ping() -> dict:
    """Повертає {"status": "ok"}."""
    return {"status": "ok"}


@app.get(
    "/student",
    response_model=StudentRead,
    tags=["service"],
    summary="Дані студента",
    operation_id="get_student",
)
def get_student() -> dict:
    """Повертає ПІБ, групу та номер варіанта з shared/student.py."""
    return {
        "student_name": STUDENT_NAME,
        "group_name": GROUP_NAME,
        "variant_number": VARIANT_NUMBER,
    }


@app.exception_handler(RequestValidationError)
async def validation_error_handler(
    request: Request, exc: RequestValidationError
) -> JSONResponse:
    """Повертає 422 без значень, які ввів клієнт (лише loc, msg, type)."""
    errors = [
        {"loc": list(e["loc"]), "msg": e["msg"], "type": e["type"]}
        for e in exc.errors()
    ]
    return JSONResponse(status_code=422, content={"detail": errors})


@app.exception_handler(sqlite3.Error)
async def database_error_handler(
    request: Request, exc: sqlite3.Error
) -> JSONResponse:
    """Технічну помилку SQLite записує в лог, клієнту - загальний текст."""
    logger.error("Помилка бази даних: %s", exc, exc_info=exc)
    return JSONResponse(
        status_code=500,
        content={"detail": "Помилка бази даних. Спробуйте пізніше."},
    )


@app.exception_handler(Exception)
async def unexpected_error_handler(
    request: Request, exc: Exception
) -> JSONResponse:
    """Неочікувана помилка: деталі в лог, клієнту - загальний текст."""
    logger.error("Неочікувана помилка: %s", exc, exc_info=exc)
    return JSONResponse(
        status_code=500, content={"detail": "Внутрішня помилка сервера."}
    )
