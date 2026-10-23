# ЛР №3. Web API на FastAPI з базою SQLite

Дисципліна: «Програмування скриптовими мовами». Студент: Галай Данило, КБ-205.
**Варіант 7: облік часу реагування на інциденти безпеки.**

Сервіс зберігає вимірювання часу реагування на інциденти. Дві таблиці
пов'язані зв'язком «одна категорія — багато записів»:

- `categories` — тип інциденту (`account`, `network`, `endpoint`);
- `records` — вимірювання: `code` (унікальний), `title`, `category_id`,
  `value` (хвилини, число ≥ 0, скінченне), `status`
  (`new`, `in_progress`, `done`).

Одиниця вимірювання — `minutes`, орієнтовний поріг для аналізу — `30.0`
(інформаційний, значення не обмежує).

## Встановлення

Усі команди виконуються з **кореня проєкту** (теки, де лежать `shared/`,
`labs/` і `requirements.txt`) в активованому віртуальному середовищі.

```powershell
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Залежності: `fastapi`, `uvicorn`, `pydantic` (їх версії зафіксовано) та
`ruff`. База даних — модуль `sqlite3` зі стандартної бібліотеки, ORM не
використовується.

## Початкове заповнення

```powershell
python -m labs.lab03.seed
```

Команда створює файл `labs/lab03/data/lab3.sqlite3`, таблиці за
`schema.sql` та в одній транзакції додає 3 категорії й 8 записів із
`data/seed.json`. Повторний запуск на непорожній базі нічого не змінює й
повідомляє про це. Щоб почати з чистої бази, зупиніть сервер і видаліть файли
`labs/lab03/data/lab3.sqlite3*`.

## Запуск API

```powershell
uvicorn labs.lab03.main:app --reload --host 127.0.0.1 --port 8000
```

- Swagger UI: <http://127.0.0.1:8000/docs>
- OpenAPI-схема: <http://127.0.0.1:8000/openapi.json>

Режим `--reload` призначений для розроблення.

## Структура

```text
labs/lab03/
├── __init__.py
├── config.py        # константи варіанта 7 (одиниця, поріг, межі, статуси)
├── schema.sql       # надана схема двох таблиць (виконується без змін)
├── database.py      # шлях до файлу SQLite, з'єднання, ініціалізація схеми
├── repository.py    # усі параметризовані SQL-запити та транзакції
├── schemas.py       # моделі Pydantic запитів і відповідей
├── seed.py          # початкове заповнення з data/seed.json
├── main.py          # FastAPI-застосунок, /ping, /student, обробники помилок
├── routers/
│   ├── __init__.py  # перетворення помилок шару даних на HTTP-помилки
│   ├── categories.py
│   └── records.py
├── data/
│   └── seed.json    # початкові дані (файл бази в Git не потрапляє)
└── README.md
```

## Маршрути

| Метод і шлях             | Дія                                    | Коди            |
|--------------------------|----------------------------------------|-----------------|
| `GET /ping`              | перевірка доступності                  | 200             |
| `GET /student`           | ПІБ, група, номер варіанта             | 200             |
| `GET /categories`        | список категорій                       | 200             |
| `POST /categories`       | створити категорію                     | 201, 409, 422   |
| `DELETE /categories/{id}`| видалити порожню категорію             | 204, 404, 409   |
| `GET /records`           | список із фільтрами та сторінками      | 200, 422        |
| `POST /records`          | створити запис                         | 201, 404, 409   |
| `POST /records/bulk`     | пакет із 1–100 записів в одній транзакції | 201, 404, 409, 422 |
| `GET /records/{id}`      | прочитати запис                        | 200, 404        |
| `PUT /records/{id}`      | замінити всі змінювані поля            | 200, 404, 409   |
| `DELETE /records/{id}`   | видалити запис                         | 204, 404        |

Параметри `GET /records`: `category_id` (> 0), `status`, `min_value`
(≥ 0), `q` (1–120 символів, буквальний підрядок у `title` з урахуванням
регістру), `limit` (1–100, типово 20), `offset` (≥ 0). Фільтри
поєднуються через AND, результат відсортовано за `id`.

## Приклади запитів

Команди для Bash; у Windows PowerShell використовуйте `curl.exe` або Swagger
UI.

```bash
curl -i "http://127.0.0.1:8000/ping"
curl -i "http://127.0.0.1:8000/records?category_id=1&status=new&limit=5&offset=0"
curl -i "http://127.0.0.1:8000/records?min_value=30"

curl -i -X POST "http://127.0.0.1:8000/records" \
  -H "Content-Type: application/json" \
  -d '{"code":"V07-TEST","title":"Навчальне вимірювання","category_id":1,"value":17.5,"status":"new"}'

curl -i -X PUT "http://127.0.0.1:8000/records/9" \
  -H "Content-Type: application/json" \
  -d '{"code":"V07-TEST","title":"Оновлене вимірювання","category_id":2,"value":22.0,"status":"in_progress"}'

curl -i -X DELETE "http://127.0.0.1:8000/records/9"
```

Скасування пакета (код `V07-01` уже є в базі), очікується `409 Conflict`,
а запис `V07-ROLLBACK` не зберігається:

```bash
curl -i -X POST "http://127.0.0.1:8000/records/bulk" \
  -H "Content-Type: application/json" \
  -d '[{"code":"V07-ROLLBACK","title":"Перший елемент пакета","category_id":1,"value":4.0,"status":"new"},{"code":"V07-01","title":"Дублікат коду","category_id":2,"value":5.0,"status":"new"}]'
```

## Перевірка стилю

```powershell
ruff check .
ruff format --check .
```

Налаштування лежать у `ruff.toml` (довжина рядка 79; правила E, W, F, I, N,
D з конвенцією pep257).
