"""Діаграми для пояснювальної записки (Graphviz): ER, логічна схема, UML класів, архітектура, варіанти використання."""
import subprocess
from pathlib import Path

OUT = Path("/home/claude/kr/diagrams")
OUT.mkdir(exist_ok=True)
FONT = 'fontname="DejaVu Sans"'


def render(name, src):
    (OUT / f"{name}.dot").write_text(src, encoding="utf-8")
    subprocess.run(["dot", "-Tpng", "-Gdpi=170", "-o", str(OUT / f"{name}.png"), str(OUT / f"{name}.dot")], check=True)


# ---------------------------------------------------------------- ER (концептуальна)
ents = {
    "airline": ("Авіакомпанія", ["<u>Код IATA</u>", "Назва", "Країна", "Телефон", "Сайт"]),
    "model": ("Модель ПС", ["<u>Виробник + модель</u>", "Кількість місць", "Категорія ICAO"]),
    "aircraft": ("Повітряне судно", ["<u>Реєстраційний номер</u>", "Рік випуску"]),
    "airport": ("Аеропорт", ["<u>Код IATA</u>", "Назва", "Місто", "Країна"]),
    "terminal": ("Термінал", ["<u>Код</u>", "Назва", "Опис"]),
    "gate": ("Гейт", ["<u>Код гейту</u>", "Макс. категорія ПС", "Працює"]),
    "flight": ("Рейс (розклад)", ["<u>Номер рейсу</u>", "Напрям", "Час", "Тривалість", "Діє з / до",
                                  "Дні виконання {1..7}"]),
    "inst": ("Виконання рейсу", ["<u>Рейс + дата</u>", "Статус", "Очікуваний час", "Фактичний час", "Примітка"]),
    "pax": ("Пасажир", ["<u>Номер паспорта</u>", "Прізвище", "Імʼя", "Дата народження", "Телефон", "E-mail"]),
    "ticket": ("Квиток", ["<u>Номер квитка</u>", "Клас", "Місце", "Ціна", "Багаж", "Зареєстрований"]),
    "user": ("Користувач системи", ["<u>Логін</u>", "Хеш пароля", "ПІБ", "Роль", "Активний", "Дата створення"]),
    "log": ("Запис журналу", ["<u>Номер запису</u>", "Дія", "Таблиця", "Ключ запису", "Подробиці", "Момент"]),
}
rels = [  # from, to, label, card_from, card_to
    ("airline", "aircraft", "експлуатує", "1", "N"),
    ("model", "aircraft", "є моделлю", "1", "N"),
    ("airline", "flight", "виконує", "1", "N"),
    ("airport", "flight", "кінцевий пункт", "1", "N"),
    ("terminal", "gate", "містить", "1", "N"),
    ("flight", "inst", "виконується", "1", "N"),
    ("aircraft", "inst", "призначено на", "0..1", "N"),
    ("gate", "inst", "обслуговує", "0..1", "N"),
    ("pax", "ticket", "має", "1", "N"),
    ("inst", "ticket", "продано на", "1", "N"),
    ("user", "log", "здійснює", "0..1", "N"),
]
src = [f'digraph ER {{ graph [rankdir=TB, splines=true, nodesep=0.3, ranksep=0.45, {FONT}]; '
       f'node [shape=plain, {FONT}, fontsize=11]; edge [{FONT}, fontsize=10, arrowhead=none, color="#334155"];']
for k, (title, attrs) in ents.items():
    rows = "".join(f'<tr><td align="left">{a}</td></tr>' for a in attrs)
    src.append(f'{k} [label=<<table border="1" cellborder="0" cellspacing="0" cellpadding="4" color="#1e3a8a">'
               f'<tr><td bgcolor="#dbe4ff"><b>{title}</b></td></tr>{rows}</table>>];')
for i, (a, b, lab, ca, cb) in enumerate(rels):
    r = f"r{i}"
    src.append(f'{r} [shape=diamond, style=filled, fillcolor="#fff7d6", label="{lab}", fontsize=10, width=1.6, height=0.6, margin=0.02];')
    src.append(f'{a} -> {r} [taillabel="{ca}"]; {r} -> {b} [headlabel="{cb}"];')
src.append("}")
render("er_diagram", "\n".join(src))

# ---------------------------------------------------------------- логічна схема (таблиці MySQL)
tables = {
    "airline": ["airline_id PK", "iata_code AK", "name AK", "country", "phone", "website"],
    "aircraft_model": ["model_id PK", "manufacturer AK1", "model_name AK1", "seat_capacity", "size_category"],
    "aircraft": ["aircraft_id PK", "reg_number AK", "model_id FK", "airline_id FK", "built_year"],
    "airport": ["airport_id PK", "iata_code AK", "name", "city", "country"],
    "terminal": ["terminal_id PK", "terminal_code AK", "terminal_name", "description"],
    "gate": ["gate_id PK", "gate_code AK", "terminal_id FK", "max_size", "is_active"],
    "flight": ["flight_id PK", "flight_number AK", "airline_id FK", "direction", "airport_id FK",
               "sched_time", "duration_min", "valid_from", "valid_to"],
    "flight_day": ["flight_id PK, FK", "day_of_week PK"],
    "flight_instance": ["instance_id PK", "flight_id FK, AK1", "flight_date AK1", "aircraft_id FK", "status",
                        "est_time", "actual_time", "gate_id FK", "remark"],
    "passenger": ["passenger_id PK", "last_name", "first_name", "passport_no AK", "birth_date", "phone", "email"],
    "ticket": ["ticket_id PK", "ticket_number AK1", "passenger_id FK, AK2", "instance_id FK, AK2", "travel_class",
               "seat", "price", "baggage_kg", "checked_in"],
    "app_user": ["user_id PK", "login AK", "password_hash", "full_name", "role", "is_active", "created_at"],
    "audit_log": ["log_id PK", "user_id FK", "action", "table_name", "record_id", "details", "created_at"],
}
num = {t: f"R{i + 1}" for i, t in enumerate(["airline", "aircraft_model", "aircraft", "airport", "terminal", "gate",
                                             "flight", "flight_day", "flight_instance", "passenger", "ticket",
                                             "app_user", "audit_log"])}
fks = [("aircraft", "model_id", "aircraft_model"), ("aircraft", "airline_id", "airline"),
       ("gate", "terminal_id", "terminal"), ("flight", "airline_id", "airline"), ("flight", "airport_id", "airport"),
       ("flight_day", "flight_id", "flight"), ("flight_instance", "flight_id", "flight"),
       ("flight_instance", "aircraft_id", "aircraft"), ("flight_instance", "gate_id", "gate"),
       ("ticket", "passenger_id", "passenger"), ("ticket", "instance_id", "flight_instance"),
       ("audit_log", "user_id", "app_user")]
src = [f'digraph S {{ graph [rankdir=LR, nodesep=0.3, ranksep=1.0, {FONT}]; node [shape=plain, {FONT}, fontsize=10.5];'
       f' edge [{FONT}, color="#475569", arrowhead=crow, arrowtail=tee, dir=both];']
for t, cols in tables.items():
    rows = ""
    for c in cols:
        name, _, tag = c.partition(" ")
        port = name
        style = f"<b><u>{name}</u></b>" if "PK" in tag else name
        rows += f'<tr><td align="left" port="{port}">{style}</td><td align="left">{("<font color=\"#64748b\">" + tag + "</font>") if tag else " "}</td></tr>'
    src.append(f'{t} [label=<<table border="1" cellborder="0" cellspacing="0" cellpadding="3" color="#0f766e">'
               f'<tr><td colspan="2" bgcolor="#ccfbf1"><b>{num[t]}. {t}</b></td></tr>{rows}</table>>];')
for child, col, parent in fks:
    pk = tables[parent][0].split()[0]
    src.append(f"{parent}:{pk}:e -> {child}:{col}:w;")
src.append("}")
render("schema_diagram", "\n".join(src))

# ---------------------------------------------------------------- UML класів
classes = {
    "App": (["- config: ?array", "+ STATUS: array", "+ STATUS_BY_DIR: array"],
            ["+ config(): array", "+ h(v): string", "+ header(title)", "+ footer()", "+ flash(type, text)",
             "+ redirect(url): never", "+ defaultDate(db): string", "+ dateParam(v, def): string"]),
    "Database": (["- pool: PDO[]"], ["+ guest(): PDO", "+ app(): PDO", "- connect(account): PDO",
                                    "+ humanError(e): string"]),
    "Auth": (["- user: ?array"], ["+ startSession()", "+ user(): ?array", "+ role(): string",
                                  "+ requireRole(...roles)", "+ login(login, pass): ?string", "+ logout()",
                                  "+ csrfField(): string", "+ checkCsrf()", "+ audit(action, table, id, det)"]),
    "CrudTable": (["- db: PDO", "- table: string", "- def: array"],
                  ["+ list(q, filters, sort, dir, page, size): array", "+ find(id): ?array", "+ lookup(col): array",
                   "+ validate(in, isNew): array", "+ insert(data): int", "+ update(id, data)", "+ delete(id)"]),
    "GateAssigner": (["- db: PDO", "+ MODE_ALL", "+ MODE_UNASSIGNED"],
                     ["+ plan(date, mode): array", "+ apply(plan): int", "- loadGates(): array",
                      "- chooseGate(gates, busy, r, cur): ?int"]),
    "Report": (["- db: PDO"], ["+ punctuality(from, to): array", "+ load(date): array", "+ gateUsage(date): array",
                               "+ paxFlow(from, to): array", "+ sendCsv(name, rows): never"]),
    "PDO": ([], ["«бібліотечний клас PHP»", "+ prepare(sql)", "+ query(sql)", "+ beginTransaction()", "+ commit()"]),
}
src = [f'digraph U {{ graph [rankdir=BT, nodesep=0.5, ranksep=0.8, {FONT}]; node [shape=plain, {FONT}, fontsize=10.5];'
       f' edge [{FONT}, fontsize=9.5, color="#334155"];']
for c, (attrs, meths) in classes.items():
    a = "".join(f'<tr><td align="left">{x}</td></tr>' for x in attrs) or '<tr><td> </td></tr>'
    m = "".join(f'<tr><td align="left">{x}</td></tr>' for x in meths)
    src.append(f'{c} [label=<<table border="1" cellborder="0" cellspacing="0" cellpadding="3" color="#6d28d9">'
               f'<tr><td bgcolor="#ede9fe"><b>{c}</b></td></tr><hr/>{a}<hr/>{m}</table>>];')
for a, b, lab in [("CrudTable", "PDO", "використовує"), ("GateAssigner", "PDO", "використовує"),
                  ("Report", "PDO", "використовує"), ("Database", "PDO", "створює"),
                  ("Auth", "Database", "використовує"), ("CrudTable", "Auth", "audit()"),
                  ("App", "Auth", "user(), csrfField()"), ("Database", "App", "config()")]:
    src.append(f'{a} -> {b} [style=dashed, arrowhead=vee, label="{lab}"];')
src.append("}")
render("uml_classes", "\n".join(src))

# ---------------------------------------------------------------- архітектура
src = f'''digraph A {{ graph [rankdir=LR, nodesep=0.4, ranksep=0.7, {FONT}, compound=true];
node [{FONT}, fontsize=11, shape=box, style="rounded,filled", fillcolor="#f1f5f9", color="#334155"];
edge [{FONT}, fontsize=10, color="#334155"];
browser [label="Веб-браузер\\n(гість, диспетчер,\\nадміністратор)", fillcolor="#e0f2fe"];
subgraph cluster_srv {{ label="Комп'ютер-сервер (localhost)"; style="rounded,dashed"; color="#64748b"; fontsize=12;
  subgraph cluster_ap {{ label="Apache + PHP 8 (XAMPP)"; style="rounded"; color="#2563eb";
    pages [label="Сторінки *.php\\nindex, dispatch, gates,\\ncheckin, reports, admin ..."];
    classes [label="Класи\\nApp, Auth, Database,\\nCrudTable, GateAssigner, Report"];
    pages -> classes;
  }}
  subgraph cluster_db {{ label="MySQL Server 8.4 - база airport_db"; style="rounded"; color="#0f766e";
    tbl [label="13 таблиць\\nR1-R13", fillcolor="#ccfbf1"];
    obj [label="Представлення (6)\\nПроцедури (3)\\nТригери (4)", fillcolor="#ccfbf1"];
  }}
}}
browser -> pages [label="HTTP\\nGET / POST\\n+ CSRF-токен"];
classes -> obj [label="PDO, обліковий запис\\nairport_guest (лише SELECT)", lhead=cluster_db];
classes -> tbl [label="PDO, обліковий запис\\nairport_app (DML, без DDL)", lhead=cluster_db];
}}'''
render("architecture", src)

# ---------------------------------------------------------------- варіанти використання
src = f'''digraph UC {{ graph [rankdir=LR, nodesep=0.25, ranksep=1.1, {FONT}]; node [{FONT}, fontsize=11]; edge [arrowhead=none, color="#475569"];
guest [shape=none, label="🧍\\nГість\\n(пасажир)"]; disp [shape=none, label="🧍\\nДиспетчер"]; admin [shape=none, label="🧍\\nАдміністратор"];
subgraph cluster_s {{ label="Інформаційно-довідникова підсистема аеропорту"; style=rounded; color="#1e3a8a";
 node [shape=ellipse, style=filled, fillcolor="#eef2ff", color="#1e3a8a"];
 u1 [label="Переглянути табло"]; u2 [label="Знайти рейс"]; u3 [label="Довідка: термінали,\\nавіакомпанії, напрямки"];
 u4 [label="Увійти в систему"]; u5 [label="Сформувати добовий план"]; u6 [label="Змінити статус,\\nчас, гейт, борт"];
 u7 [label="Автопризначення гейтів"]; u8 [label="Зареєструвати пасажира"]; u9 [label="Сформувати звіти, CSV"];
 u10 [label="Вести довідники (CRUD)"]; u11 [label="Редагувати дні розкладу"]; u12 [label="Керувати користувачами"];
 u13 [label="Переглянути журнал аудиту"];
}}
guest -> u1; guest -> u2; guest -> u3;
disp -> u4; disp -> u5; disp -> u6; disp -> u7; disp -> u8; disp -> u9;
admin -> u4; admin -> u10; admin -> u11; admin -> u12; admin -> u13;
admin -> disp [label="успадковує\\nправа", arrowhead=empty, style=dashed, fontsize=9, fontname="DejaVu Sans"];
disp -> guest [label="успадковує\\nправа", arrowhead=empty, style=dashed, fontsize=9, fontname="DejaVu Sans"];
}}'''
render("use_cases", src)
print(sorted(p.name for p in OUT.glob("*.png")))
