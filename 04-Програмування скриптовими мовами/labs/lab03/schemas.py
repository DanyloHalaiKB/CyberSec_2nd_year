"""Pydantic-моделі запитів і відповідей (Pydantic 2)."""

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

from labs.lab03 import config


class CategoryCreate(BaseModel):
    """Тіло запиту для створення категорії."""

    model_config = ConfigDict(str_strip_whitespace=True, extra="forbid")

    name: str = Field(
        min_length=config.NAME_MIN,
        max_length=config.NAME_MAX,
        description="Унікальна назва категорії (тип інциденту).",
        examples=["account"],
    )


class CategoryRead(CategoryCreate):
    """Категорія у відповіді: id створює база даних."""

    id: int = Field(gt=0, description="Ідентифікатор категорії.")


class RecordCreate(BaseModel):
    """Тіло запиту для створення запису; id клієнт не задає."""

    model_config = ConfigDict(str_strip_whitespace=True, extra="forbid")

    code: str = Field(
        min_length=config.CODE_MIN,
        max_length=config.CODE_MAX,
        description="Унікальний код вимірювання.",
        examples=["V07-TEST"],
    )
    title: str = Field(
        min_length=config.TITLE_MIN,
        max_length=config.TITLE_MAX,
        description="Назва вимірювання.",
        examples=["Вимірювання реагування"],
    )
    category_id: int = Field(
        gt=0,
        strict=True,
        description="Ідентифікатор наявної категорії.",
        examples=[1],
    )
    value: float = Field(
        ge=config.VALUE_MIN,
        le=config.VALUE_MAX,
        allow_inf_nan=False,
        strict=True,
        description="Час реагування в хвилинах (число не менше 0).",
        examples=[17.5],
    )
    status: config.Status = Field(
        description="Стан перевірки: new, in_progress або done.",
        examples=["new"],
    )


class RecordReplace(RecordCreate):
    """Тіло PUT: усі змінювані поля обов'язкові (повна заміна)."""


class RecordRead(RecordCreate):
    """Запис у відповіді: змінювані поля, id та назва категорії."""

    id: int = Field(gt=0, description="Ідентифікатор запису.")
    category_name: str = Field(description="Назва категорії (JOIN).")


class PingRead(BaseModel):
    """Відповідь перевірки доступності."""

    status: Literal["ok"]


class StudentRead(BaseModel):
    """Дані студента з shared/student.py."""

    student_name: str
    group_name: str
    variant_number: int


class ErrorRead(BaseModel):
    """Тіло відповіді з помилкою (HTTPException)."""

    detail: str


class SeedCategory(CategoryCreate):
    """Категорія з seed.json: id задається явно."""

    id: int = Field(gt=0, strict=True)


class SeedData(BaseModel):
    """Вміст seed.json: категорії та записи початкового набору."""

    model_config = ConfigDict(extra="forbid")

    categories: list[SeedCategory] = Field(min_length=1)
    records: list[RecordCreate] = Field(min_length=1)

    @model_validator(mode="after")
    def check_consistency(self) -> "SeedData":
        """Перевіряє унікальність і посилання до запису в базу."""
        ids = [category.id for category in self.categories]
        names = [category.name for category in self.categories]
        codes = [record.code for record in self.records]
        if len(set(ids)) != len(ids):
            raise ValueError("id категорій у seed.json мають бути унікальними")
        if len(set(names)) != len(names):
            raise ValueError(
                "назви категорій у seed.json мають бути унікальними"
            )
        if len(set(codes)) != len(codes):
            raise ValueError("code записів у seed.json мають бути унікальними")
        unknown = {r.category_id for r in self.records} - set(ids)
        if unknown:
            raise ValueError(
                f"записи посилаються на невідомі категорії: {sorted(unknown)}"
            )
        return self
