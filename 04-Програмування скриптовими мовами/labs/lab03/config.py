"""Параметри варіанта 7: облік часу реагування на інциденти.

Предметна область: сервіс зберігає вимірювання часу реагування на
інциденти інформаційної безпеки. Категорія визначає тип інциденту
(account, network, endpoint), поле value - тривалість реагування в
хвилинах, status - стан перевірки вимірювання.
"""

import sys
from typing import Literal, get_args

DOMAIN_TITLE = "Облік часу реагування на інциденти"
DOMAIN_DESCRIPTION = (
    "Сервіс зберігає навчальні вимірювання часу реагування на інциденти "
    "безпеки. **Категорія** визначає тип інциденту (account, network, "
    "endpoint); **value** - тривалість реагування в **хвилинах** "
    "(число не менше 0, скінченне); **status** - стан перевірки "
    "вимірювання: new, in_progress або done. Орієнтовний поріг для "
    "аналізу - 30.0 хвилин (не обмежує значення)."
)

# Одиниця вимірювання та поріг варіанта
UNIT = "minutes"
THRESHOLD = 30.0

# Межі value: не менше 0 і скінченне (верхня межа відхиляє нескінченність)
VALUE_MIN = 0.0
VALUE_MAX = sys.float_info.max  # 1.7976931348623157e308

# Допустимі статуси опрацювання запису
Status = Literal["new", "in_progress", "done"]
STATUSES = get_args(Status)

# Обмеження довжин рядків (узгоджені з CHECK у schema.sql)
NAME_MIN, NAME_MAX = 2, 40
CODE_MIN, CODE_MAX = 3, 40
TITLE_MIN, TITLE_MAX = 3, 120

# Параметри списків і пакетів
DEFAULT_LIMIT = 20
MAX_LIMIT = 100
SEARCH_MIN, SEARCH_MAX = 1, 120
BATCH_MIN, BATCH_MAX = 1, 100
