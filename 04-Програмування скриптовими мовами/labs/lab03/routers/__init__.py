"""Маршрути FastAPI та перетворення помилок шару даних на HTTP-помилки."""

from fastapi import HTTPException

from labs.lab03.repository import (
    NotFoundError,
    RepositoryError,
)


def http_error(error: RepositoryError) -> HTTPException:
    """Перетворює помилку шару даних на HTTP-помилку для клієнта.

    Не знайдено - 404; дублікат, непорожня категорія та порушення
    обмежень - 409. У повідомленні немає SQL, шляхів чи трасування.
    """
    if isinstance(error, NotFoundError):
        return HTTPException(status_code=404, detail=str(error))
    return HTTPException(status_code=409, detail=str(error))
