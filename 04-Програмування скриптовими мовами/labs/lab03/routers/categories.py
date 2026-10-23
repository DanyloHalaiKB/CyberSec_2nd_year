"""Маршрути ресурсу /categories."""

from typing import Annotated

from fastapi import APIRouter, Path

from labs.lab03 import repository
from labs.lab03.routers import http_error
from labs.lab03.schemas import CategoryCreate, CategoryRead, ErrorRead

router = APIRouter(prefix="/categories", tags=["categories"])


@router.get(
    "",
    response_model=list[CategoryRead],
    summary="Список категорій",
    description="Повертає всі категорії (типи інцидентів) за зростанням id.",
    operation_id="list_categories",
)
def list_categories() -> list[dict]:
    """Повертає список категорій."""
    return repository.list_categories()


@router.post(
    "",
    response_model=CategoryRead,
    status_code=201,
    summary="Створити категорію",
    description="Створює категорію; id надає база даних.",
    operation_id="create_category",
    responses={
        409: {
            "model": ErrorRead,
            "description": "Категорія з такою назвою вже існує.",
        }
    },
)
def create_category(body: CategoryCreate) -> dict:
    """Створює категорію."""
    try:
        return repository.create_category(body.name)
    except repository.RepositoryError as error:
        raise http_error(error) from error


@router.delete(
    "/{category_id}",
    status_code=204,
    summary="Видалити порожню категорію",
    description="Видаляє категорію, яка не містить записів.",
    operation_id="delete_category",
    responses={
        404: {"model": ErrorRead, "description": "Категорію не знайдено."},
        409: {
            "model": ErrorRead,
            "description": "Категорія містить записи.",
        },
    },
)
def delete_category(
    category_id: Annotated[
        int, Path(gt=0, description="Ідентифікатор категорії (> 0).")
    ],
) -> None:
    """Видаляє порожню категорію."""
    try:
        repository.delete_category(category_id)
    except repository.RepositoryError as error:
        raise http_error(error) from error
