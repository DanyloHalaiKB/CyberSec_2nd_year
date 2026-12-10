"""Генератор скрипта тестових даних 03_insert_data.sql (детермінований, seed=7)."""
import random
from datetime import date, datetime, timedelta

random.seed(7)
OUT = "/home/claude/kr/sql/03_insert_data.sql"

airlines = [  # iata, name, country, phone, website
    ("PS", "Ukraine International Airlines", "Україна", "+380322960101", "https://www.flyuia.com"),
    ("LO", "LOT Polish Airlines", "Польща", "+380322960202", "https://www.lot.com"),
    ("W6", "Wizz Air", "Угорщина", "+380322960303", "https://wizzair.com"),
    ("FR", "Ryanair", "Ірландія", None, "https://www.ryanair.com"),
    ("LH", "Lufthansa", "Німеччина", "+380322960505", "https://www.lufthansa.com"),
    ("OS", "Austrian Airlines", "Австрія", "+380322960606", "https://www.austrian.com"),
    ("TK", "Turkish Airlines", "Туреччина", "+380322960707", "https://www.turkishairlines.com"),
    ("7W", "Windrose Airlines", "Україна", "+380322960808", None),
]
models = [  # manufacturer, name, seats, size
    ("Boeing", "737-800", 186, "C"),
    ("Airbus", "A320neo", 180, "C"),
    ("Airbus", "A321neo", 230, "C"),
    ("Embraer", "E195", 120, "C"),
    ("Embraer", "ERJ-145", 50, "B"),
    ("Boeing", "787-9", 290, "E"),
    ("Airbus", "A330-300", 300, "E"),
    ("Boeing", "767-300ER", 260, "D"),
]
aircraft = [  # reg, model idx (1-based), airline iata, year
    ("UR-PSA", 1, "PS", 2014), ("UR-PSB", 1, "PS", 2015), ("UR-PSC", 8, "PS", 2008),
    ("SP-LWA", 4, "LO", 2019), ("SP-LWB", 1, "LO", 2017), ("SP-LWC", 4, "LO", 2020),
    ("HA-LXA", 3, "W6", 2022), ("HA-LXB", 2, "W6", 2021),
    ("EI-DCL", 1, "FR", 2016),
    ("D-AINA", 2, "LH", 2018), ("D-AINB", 2, "LH", 2019),
    ("OE-LBA", 2, "OS", 2020),
    ("TC-LLA", 6, "TK", 2021), ("TC-LLB", 7, "TK", 2013),
    ("UR-RWA", 5, "7W", 2006), ("UR-RWB", 5, "7W", 2007),
]
airports = [  # iata, name, city, country
    ("WAW", "Warsaw Chopin Airport", "Варшава", "Польща"),
    ("KRK", "Kraków John Paul II Airport", "Краків", "Польща"),
    ("VIE", "Vienna International Airport", "Відень", "Австрія"),
    ("MUC", "Munich Airport", "Мюнхен", "Німеччина"),
    ("FRA", "Frankfurt Airport", "Франкфурт-на-Майні", "Німеччина"),
    ("IST", "Istanbul Airport", "Стамбул", "Туреччина"),
    ("BUD", "Budapest Ferenc Liszt International Airport", "Будапешт", "Угорщина"),
    ("KBP", "Boryspil International Airport", "Київ", "Україна"),
    ("ODS", "Odesa International Airport", "Одеса", "Україна"),
    ("BCN", "Josep Tarradellas Barcelona-El Prat Airport", "Барселона", "Іспанія"),
    ("LTN", "London Luton Airport", "Лондон", "Велика Британія"),
    ("DXB", "Dubai International Airport", "Дубай", "ОАЕ"),
    ("FCO", "Rome Fiumicino Airport", "Рим", "Італія"),
]
terminals = [
    ("A", "Термінал A", "Основний термінал: реєстрація на 1-му поверсі, гейти A1-A6 на 2-му поверсі"),
    ("B", "Термінал B", "Північний термінал для широкофюзеляжних ПС, гейти B1-B4"),
]
gates = [  # code, terminal code, max_size, active
    ("A1", "A", "C", 1), ("A2", "A", "C", 1), ("A3", "A", "C", 1), ("A4", "A", "C", 0),
    ("A5", "A", "D", 1), ("A6", "A", "B", 1),
    ("B1", "B", "E", 1), ("B2", "B", "E", 1), ("B3", "B", "C", 1), ("B4", "B", "C", 1),
]
DAILY = [1, 2, 3, 4, 5, 6, 7]
flights = [  # number, airline, dir, airport, time, duration, days, default aircraft reg
    ("PS701", "PS", "DEP", "WAW", "07:10", 85, DAILY, "UR-PSA"),
    ("PS702", "PS", "ARR", "WAW", "11:40", 85, DAILY, "UR-PSA"),
    ("LO752", "LO", "DEP", "WAW", "09:20", 80, DAILY, "SP-LWB"),
    ("LO751", "LO", "ARR", "WAW", "08:30", 80, DAILY, "SP-LWB"),
    ("W61705", "W6", "DEP", "BUD", "10:15", 75, [1, 3, 5, 7], "HA-LXB"),
    ("W61706", "W6", "ARR", "BUD", "14:05", 75, [1, 3, 5, 7], "HA-LXB"),
    ("FR2741", "FR", "DEP", "LTN", "06:30", 175, [2, 4, 6], "EI-DCL"),
    ("FR2742", "FR", "ARR", "LTN", "22:50", 175, [2, 4, 6], "EI-DCL"),
    ("LH1491", "LH", "DEP", "MUC", "12:45", 110, DAILY, "D-AINA"),
    ("LH1490", "LH", "ARR", "MUC", "11:55", 110, DAILY, "D-AINA"),
    ("OS632", "OS", "DEP", "VIE", "13:30", 90, [1, 2, 3, 4, 5], "OE-LBA"),
    ("OS631", "OS", "ARR", "VIE", "12:40", 90, [1, 2, 3, 4, 5], "OE-LBA"),
    ("TK444", "TK", "DEP", "IST", "15:10", 150, DAILY, "TC-LLA"),
    ("TK443", "TK", "ARR", "IST", "14:00", 150, DAILY, "TC-LLB"),
    ("PS117", "PS", "DEP", "DXB", "17:30", 300, [1, 4], "UR-PSC"),
    ("PS118", "PS", "ARR", "DXB", "16:20", 300, [1, 4], "UR-PSC"),
    ("7W121", "7W", "DEP", "ODS", "08:00", 70, [1, 2, 3, 4, 5, 6], "UR-RWA"),
    ("7W122", "7W", "ARR", "ODS", "19:40", 70, [1, 2, 3, 4, 5, 6], "UR-RWA"),
    ("PS501", "PS", "DEP", "BCN", "16:00", 200, [3, 6], "UR-PSB"),
    ("PS502", "PS", "ARR", "BCN", "23:30", 200, [3, 6], "UR-PSB"),
    ("LO3906", "LO", "DEP", "KRK", "18:20", 55, DAILY, "SP-LWA"),
    ("LO3905", "LO", "ARR", "KRK", "17:30", 55, DAILY, "SP-LWA"),
    ("W62233", "W6", "DEP", "FCO", "19:10", 140, [2, 5, 7], "HA-LXA"),
    ("W62234", "W6", "ARR", "FCO", "18:15", 140, [2, 5, 7], "HA-LXA"),
]
VALID_FROM, VALID_TO = "2026-10-25", "2027-03-27"   # зимовий сезон IATA
HIST = [date(2026, 12, 1) + timedelta(d) for d in range(7)]       # виконані дні
FUT = [date(2026, 12, 8) + timedelta(d) for d in range(7)]        # заплановані дні

last_names = ["Kovalenko", "Bondarenko", "Tkachenko", "Kravchenko", "Oliinyk", "Shevchenko", "Koval",
              "Polishchuk", "Boiko", "Melnyk", "Marchenko", "Savchenko", "Rudenko", "Moroz", "Lysenko",
              "Petrenko", "Klymenko", "Pavlenko", "Ponomarenko", "Kuzmenko", "Nowak", "Kowalski",
              "Wisniewski", "Muller", "Schmidt", "Weber", "Horvath", "Szabo", "Yilmaz", "Demir",
              "Smith", "Brown", "Rossi", "Garcia", "Novak", "Hrytsenko", "Danyliuk", "Romaniuk",
              "Fedoruk", "Stasiuk"]
first_names = ["Olena", "Andrii", "Iryna", "Taras", "Oksana", "Dmytro", "Nataliia", "Serhii", "Yuliia",
               "Bohdan", "Sofiia", "Maksym", "Anna", "Ivan", "Khrystyna", "Ostap", "Mariia", "Roman",
               "Piotr", "Katarzyna", "Thomas", "Laura", "Mehmet", "Elif", "John", "Emma", "Marco",
               "Lucia", "Danylo", "Viktoriia"]

N_PAX = 3000
passengers = []
used_pp = set()
for i in range(N_PAX):
    ln = random.choice(last_names)
    fn = random.choice(first_names)
    while True:
        pp = random.choice(["FA", "FB", "FC", "FE", "EK", "PL", "DE"]) + f"{random.randint(100000, 999999)}"
        if pp not in used_pp:
            used_pp.add(pp)
            break
    bd = date(1950, 1, 1) + timedelta(random.randint(0, 20000))
    phone = f"+38067{random.randint(1000000, 9999999)}" if random.random() < 0.8 else None
    email = f"{fn.lower()}.{ln.lower()}{i}@example.com" if random.random() < 0.85 else None
    passengers.append((ln.upper(), fn.upper(), pp, bd.isoformat(), phone, email))

model_by_reg = {a[0]: models[a[1] - 1] for a in aircraft}
fl = {f[0]: f for f in flights}


def instances_for(d):
    return [f for f in flights if d.isoweekday() in f[6]]


def window(direction, base):
    if direction == "DEP":
        return base - timedelta(minutes=50), base + timedelta(minutes=10)
    return base - timedelta(minutes=15), base + timedelta(minutes=40)


gate_list = [g for g in gates if g[3] == 1]


def greedy_assign(items):
    """items: list of (key, direction, base_dt, size). Найменший достатній гейт (best-fit),
    серед однакових - той, що звільнився найпізніше (менше простою)."""
    busy = {g[0]: [] for g in gate_list}
    res = {}
    for key, direction, base, size in sorted(items, key=lambda x: window(x[1], x[2])[0]):
        s, e = window(direction, base)
        cands = []
        for code, _t, gmax, _a in gate_list:
            if size > gmax:
                continue
            if any(s < be and bs < e for bs, be in busy[code]):
                continue
            last_end = max([be for _bs, be in busy[code]], default=datetime.min)
            cands.append((gmax, -last_end.timestamp() if last_end != datetime.min else 0, code))
        if cands:
            cands.sort()
            code = cands[0][2]
            busy[code].append((s, e))
            res[key] = code
        else:
            res[key] = None
    return res


def q(v):
    if v is None:
        return "NULL"
    if isinstance(v, (int, float)):
        return str(v)
    return "'" + str(v).replace("'", "''") + "'"


L = []
w = L.append
w("""-- =====================================================================
-- Курсова робота, варіант 7 «Інформаційно-довідникова підсистема аеропорту»
-- Скрипт 3. Наповнення БД тестовими даними (DML)
-- Запускати після 01_create_schema.sql і 02_views_routines_triggers.sql.
-- Усі дані вигадані (навчальна модель); номери телефонів і e-mail - фіктивні,
-- домен example.com зарезервовано саме для прикладів.
-- Період даних: 01.12.2026-07.12.2026 - виконані рейси (є фактичний час),
--               08.12.2026-14.12.2026 - заплановані рейси.
-- Скрипт згенеровано детерміновано (tools/gen_data.py, seed = 7).
-- =====================================================================

SET NAMES utf8mb4;
USE airport_db;
""")

w("-- R1. Авіакомпанії")
w("INSERT INTO airline (iata_code, name, country, phone, website) VALUES")
w(",\n".join(f"  ({q(a[0])}, {q(a[1])}, {q(a[2])}, {q(a[3])}, {q(a[4])})" for a in airlines) + ";\n")

w("-- R2. Моделі повітряних суден")
w("INSERT INTO aircraft_model (manufacturer, model_name, seat_capacity, size_category) VALUES")
w(",\n".join(f"  ({q(m[0])}, {q(m[1])}, {m[2]}, {q(m[3])})" for m in models) + ";\n")

w("-- R3. Борти (авіакомпанію шукаємо за кодом IATA, щоб не залежати від значень AUTO_INCREMENT)")
w("INSERT INTO aircraft (reg_number, model_id, airline_id, built_year)")
w("SELECT v.reg, v.model_id, al.airline_id, v.yr FROM (VALUES")
w(",\n".join(f"  ROW({q(a[0])}, {a[1]}, {q(a[2])}, {a[3]})" for a in aircraft))
w(") AS v (reg, model_id, iata, yr)\nJOIN airline al ON al.iata_code = v.iata;\n")

w("-- R4. Аеропорти сполучення")
w("INSERT INTO airport (iata_code, name, city, country) VALUES")
w(",\n".join(f"  ({q(a[0])}, {q(a[1])}, {q(a[2])}, {q(a[3])})" for a in airports) + ";\n")

w("-- R5. Термінали")
w("INSERT INTO terminal (terminal_code, terminal_name, description) VALUES")
w(",\n".join(f"  ({q(t[0])}, {q(t[1])}, {q(t[2])})" for t in terminals) + ";\n")

w("-- R6. Гейти (A4 - на ремонті, is_active = 0)")
w("INSERT INTO gate (gate_code, terminal_id, max_size, is_active)")
w("SELECT v.code, t.terminal_id, v.max_size, v.act FROM (VALUES")
w(",\n".join(f"  ROW({q(g[0])}, {q(g[1])}, {q(g[2])}, {g[3]})" for g in gates))
w(") AS v (code, term, max_size, act)\nJOIN terminal t ON t.terminal_code = v.term;\n")

w("-- R7. Регулярні рейси, зимовий розклад")
w("INSERT INTO flight (flight_number, airline_id, direction, airport_id, sched_time, duration_min, valid_from, valid_to)")
w("SELECT v.num, al.airline_id, v.dir, ap.airport_id, v.t, v.dur, " + q(VALID_FROM) + ", " + q(VALID_TO) + " FROM (VALUES")
w(",\n".join(f"  ROW({q(f[0])}, {q(f[1])}, {q(f[2])}, {q(f[3])}, {q(f[4] + ':00')}, {f[5]})" for f in flights))
w(") AS v (num, al_code, dir, ap_code, t, dur)\nJOIN airline al ON al.iata_code = v.al_code\nJOIN airport ap ON ap.iata_code = v.ap_code;\n")

w("-- R8. Дні виконання рейсів (1 - пн, ..., 7 - нд)")
w("INSERT INTO flight_day (flight_id, day_of_week)")
w("SELECT f.flight_id, v.dow FROM (VALUES")
rows = []
for f in flights:
    for d in f[6]:
        rows.append(f"  ROW({q(f[0])}, {d})")
w(",\n".join(rows))
w(") AS v (num, dow)\nJOIN flight f ON f.flight_number = v.num;\n")

w("""-- R9. Виконання рейсів формуємо АВТОМАТИЧНО процедурою з розкладу:
-- спершу на 01-07.12, далі призначаємо борти, потім на 08-14.12 -
-- процедура сама підставить борт, який виконував рейс востаннє.
CALL sp_generate_period('2026-12-01', '2026-12-07');
""")
w("UPDATE flight_instance fi\nJOIN flight f ON f.flight_id = fi.flight_id\nJOIN (VALUES")
w(",\n".join(f"  ROW({q(f[0])}, {q(f[7])})" for f in flights))
w(") AS v (num, reg) ON v.num = f.flight_number\nJOIN aircraft a ON a.reg_number = v.reg\n"
  "SET fi.aircraft_id = a.aircraft_id\nWHERE fi.flight_date BETWEEN '2026-12-01' AND '2026-12-07';\n")
w("CALL sp_generate_period('2026-12-08', '2026-12-14');\n")

w("-- R10. Пасажири")
w("INSERT INTO passenger (last_name, first_name, passport_no, birth_date, phone, email) VALUES")
w(",\n".join(f"  ({q(p[0])}, {q(p[1])}, {q(p[2])}, {q(p[3])}, {q(p[4])}, {q(p[5])})" for p in passengers) + ";\n")

# ---- квитки ----
tickets = []
tno = 5660000000001
special = ("7W121", date(2026, 12, 9))  # рейс, на який продано всі місця (демонстрація тригера)
hist_checkin = {}
for d in HIST + FUT:
    for f in instances_for(d):
        m = model_by_reg[f[7]]
        cap = m[2]
        if (f[0], d) == special:
            n = cap
        else:
            n = max(5, round(cap * random.uniform(0.06, 0.32)))
        n = min(n, N_PAX)
        pax = random.sample(range(1, N_PAX + 1), n)
        seats = [f"{r}{c}" for r in range(1, 60) for c in "ABCDEF"]
        random.shuffle(seats)
        for k, p in enumerate(pax):
            cls = "BUSINESS" if random.random() < 0.08 else "ECONOMY"
            base = 40 + f[5] * 0.9
            price = round(base * (2.8 if cls == "BUSINESS" else 1) * random.uniform(0.7, 1.6), 2)
            bag = random.choice([0, 0, 0, 10, 15, 20, 23, 23])
            if d in HIST:
                ci = 1 if random.random() > 0.03 else 0
            elif d == FUT[0]:
                ci = 1 if random.random() < 0.4 else 0
            else:
                ci = 0
            seat = seats[k] if ci else None
            tickets.append((str(tno), p, f[0], d.isoformat(), cls, seat, price, bag, ci))
            tno += 1

w(f"-- R11. Квитки ({len(tickets)} шт.). Рейс знаходимо за номером і датою.")
w("-- На 7W121 від 09.12.2026 продано всі 50 місць - для демонстрації тригера trg_ticket_bi.")
for i in range(0, len(tickets), 400):
    chunk = tickets[i:i + 400]
    w("INSERT INTO ticket (ticket_number, passenger_id, instance_id, travel_class, seat, price, baggage_kg, checked_in)")
    w("SELECT v.tn, v.pax, fi.instance_id, v.cls, v.seat, v.price, v.bag, v.ci FROM (VALUES")
    w(",\n".join(f"  ROW({q(t[0])}, {t[1]}, {q(t[2])}, {q(t[3])}, {q(t[4])}, {q(t[5])}, {t[6]}, {t[7]}, {t[8]})"
                  for t in chunk))
    w(") AS v (tn, pax, num, d, cls, seat, price, bag, ci)\nJOIN flight f ON f.flight_number = v.num\n"
      "JOIN flight_instance fi ON fi.flight_id = f.flight_id AND fi.flight_date = v.d;\n")

# ---- історія виконання 01-07.12 ----
hist = []
for d in HIST:
    items = []
    rec = {}
    for f in instances_for(d):
        sched = datetime.combine(d, datetime.strptime(f[4], "%H:%M").time())
        r = random.random()
        if r < 0.025:
            rec[f[0]] = ("CANCELLED", None, None, "Рейс скасовано авіакомпанією")
            continue
        if r < 0.70:
            delay = random.randint(-8, 9)
            est = None
        elif r < 0.90:
            delay = random.randint(16, 60)
            est = sched + timedelta(minutes=5 * round(delay / 5))
        else:
            delay = random.randint(61, 190)
            est = sched + timedelta(minutes=5 * round(delay / 5))
        actual = sched + timedelta(minutes=delay)
        status = "DEPARTED" if f[2] == "DEP" else "LANDED"
        remark = None
        if delay > 60:
            remark = random.choice(["Пізнє прибуття літака", "Погодні умови", "Технічні причини"])
        rec[f[0]] = (status, est, actual, remark)
        items.append((f[0], f[2], est or sched, model_by_reg[f[7]][3]))
    assign = greedy_assign(items)
    for num, (st, est, act, rm) in rec.items():
        hist.append((num, d.isoformat(), st, est, act, assign.get(num), rm))

w("-- Історія виконання рейсів 01-07.12: статуси, затримки, гейти.")
w("-- Гейти розподілено тим самим жадібним алгоритмом, що й у застосунку;")
w("-- тригер trg_instance_bu перевіряє кожне оновлення (розмір ПС / активність гейту).")
w("UPDATE flight_instance fi\nJOIN flight f ON f.flight_id = fi.flight_id\nJOIN (VALUES")
w(",\n".join(
    f"  ROW({q(h[0])}, {q(h[1])}, {q(h[2])}, {q(h[3].strftime('%Y-%m-%d %H:%M:%S') if h[3] else None)}, "
    f"{q(h[4].strftime('%Y-%m-%d %H:%M:%S') if h[4] else None)}, {q(h[5])}, {q(h[6])})" for h in hist))
w(") AS v (num, d, st, est, act, gate_code, remark)\n  ON v.num = f.flight_number AND fi.flight_date = v.d\n"
  "LEFT JOIN gate g ON g.gate_code = v.gate_code\n"
  "SET fi.status = v.st, fi.est_time = v.est, fi.actual_time = v.act, fi.gate_id = g.gate_id, fi.remark = v.remark;\n")

w("""-- Стан на 08.12.2026: частина рейсів відкрила реєстрацію,
-- а двом рейсам диспетчер ВРУЧНУ поставив той самий гейт A1 з перетином у часі -
-- конфлікт має виявити представлення v_gate_conflicts, а виправити - автопризначення гейтів.
UPDATE flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
SET fi.status = 'CHECKIN'
WHERE fi.flight_date = '2026-12-08' AND f.direction = 'DEP' AND f.sched_time < '12:00:00';

UPDATE flight_instance fi
JOIN flight f ON f.flight_id = fi.flight_id
JOIN gate g ON g.gate_code = 'A1'
SET fi.gate_id = g.gate_id
WHERE fi.flight_date = '2026-12-08' AND f.flight_number IN ('LO751', 'LO752');

UPDATE flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
SET fi.status = 'DELAYED', fi.est_time = '2026-12-08 14:55:00', fi.remark = 'Пізнє прибуття літака'
WHERE fi.flight_date = '2026-12-08' AND f.flight_number = 'TK443';
""")

# ---- користувачі ----
import subprocess
def bcrypt(pw):
    return subprocess.check_output(["php", "-r", f"echo password_hash('{pw}', PASSWORD_BCRYPT);"]).decode()

users = [
    ("admin", bcrypt("Admin#2026"), "Галай Данило (адміністратор)", "admin", 1),
    ("dispatcher", bcrypt("Disp#2026"), "Коваленко Олена (диспетчер)", "dispatcher", 1),
    ("dispatcher2", bcrypt("Disp2#2026"), "Мельник Тарас (диспетчер)", "dispatcher", 1),
    ("o.boiko", bcrypt("Boiko#2026"), "Бойко Ольга (диспетчер)", "dispatcher", 1),
    ("old.admin", bcrypt("Old#2026"), "Колишній адміністратор", "admin", 0),
]
w("""-- R12. Користувачі системи. Паролі зберігаються ЛИШЕ у вигляді bcrypt-хешу
-- (PHP password_hash). Тестові паролі наведено в KR-guide.md; після першого
-- запуску їх слід змінити. old.admin вимкнено (is_active = 0).""")
w("INSERT INTO app_user (login, password_hash, full_name, role, is_active) VALUES")
w(",\n".join(f"  ({q(u[0])}, {q(u[1])}, {q(u[2])}, {q(u[3])}, {u[4]})" for u in users) + ";\n")

w("""-- R13. Журнал аудиту: прибираємо службові записи, які тригер створив під час
-- первинного завантаження даних, і фіксуємо сам факт ініціалізації.
DELETE FROM audit_log;
INSERT INTO audit_log (user_id, action, table_name, record_id, details) VALUES
  (1, 'DB_INIT', NULL, NULL, 'Початкове наповнення БД тестовими даними'),
  (1, 'LOGIN_OK', 'app_user', 1, 'Вхід адміністратора'),
  (2, 'LOGIN_OK', 'app_user', 2, 'Вхід диспетчера'),
  (NULL, 'LOGIN_FAIL', 'app_user', NULL, 'Невдала спроба входу: login=root'),
  (3, 'LOGIN_OK', 'app_user', 3, 'Вхід диспетчера');

-- Перевірка: кількість кортежів у кожному відношенні
SELECT 'airline' AS tbl, COUNT(*) AS cnt FROM airline
UNION ALL SELECT 'aircraft_model', COUNT(*) FROM aircraft_model
UNION ALL SELECT 'aircraft', COUNT(*) FROM aircraft
UNION ALL SELECT 'airport', COUNT(*) FROM airport
UNION ALL SELECT 'terminal', COUNT(*) FROM terminal
UNION ALL SELECT 'gate', COUNT(*) FROM gate
UNION ALL SELECT 'flight', COUNT(*) FROM flight
UNION ALL SELECT 'flight_day', COUNT(*) FROM flight_day
UNION ALL SELECT 'flight_instance', COUNT(*) FROM flight_instance
UNION ALL SELECT 'passenger', COUNT(*) FROM passenger
UNION ALL SELECT 'ticket', COUNT(*) FROM ticket
UNION ALL SELECT 'app_user', COUNT(*) FROM app_user
UNION ALL SELECT 'audit_log', COUNT(*) FROM audit_log;
""")

open(OUT, "w", encoding="utf-8").write("\n".join(L))
print("tickets", len(tickets), "hist", len(hist))
