"""Наскрізна перевірка сайту + скріншоти для пояснювальної записки."""
import re
import sys
from playwright.sync_api import sync_playwright

BASE = "http://127.0.0.1:8080/"
OUT = "/home/claude/kr/screens/"
problems = []
CHECKS = []


def shot(page, name, full=True):
    page.screenshot(path=OUT + name + ".png", full_page=full)


def check(page, must=None):
    CHECKS.append(must)
    txt = page.content()
    if "Внутрішня помилка" in txt or "Fatal error" in txt or "Warning:" in txt:
        problems.append(("server error", page.url))
    if must and must not in txt:
        problems.append(("missing: " + must, page.url))


def login(page, user, pw):
    page.goto(BASE + "login.php")
    page.fill("input[name=login]", user)
    page.fill("input[name=password]", pw)
    page.click("form.grid-form button")
    page.wait_for_load_state()


with sync_playwright() as p:
    b = p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--lang=uk-UA"], env={"LANGUAGE": "uk", "LANG": "uk_UA.UTF-8", "PATH": "/usr/bin:/bin"})
    ctx = b.new_context(viewport={"width": 1366, "height": 800}, locale="uk-UA")
    page = ctx.new_page()
    page.on("console", lambda m: m.type == "error" and problems.append(("console", m.text)))
    page.on("dialog", lambda d: d.accept())

    # ---- гість ----
    page.goto(BASE + "index.php?date=2026-12-08&dir=DEP"); check(page, "PS701"); shot(page, "01_board_dep")
    page.goto(BASE + "index.php?date=2026-12-08&dir=ARR"); check(page, "TK443"); shot(page, "02_board_arr")
    page.goto(BASE + "index.php?date=2026-12-03&dir=DEP&q=Варшава"); check(page, "LO752"); shot(page, "03_board_search")
    page.goto(BASE + "index.php?date=2026-12-01&dir=DEP")
    page.click("td.flt a >> nth=0"); check(page, "Авіакомпанія"); shot(page, "04_flight_card")
    page.goto(BASE + "info.php"); check(page, "Термінал A"); shot(page, "05_info")
    page.goto(BASE + "dispatch.php"); check(page, "доступна лише персоналу")
    page.goto(BASE + "admin.php"); check(page, "Вхід для персоналу")

    # ---- невдалий вхід ----
    login(page, "dispatcher", "wrong"); check(page, "Невірний логін або пароль"); shot(page, "06_login_fail", False)

    # ---- диспетчер ----
    login(page, "dispatcher", "Disp#2026"); check(page, "добовий план")
    page.goto(BASE + "dispatch.php?date=2026-12-08&dir=DEP"); check(page, "Конфлікти гейтів"); shot(page, "07_dispatch_conflict")
    page.goto(BASE + "gates.php?date=2026-12-08&mode=all"); check(page, "Застосувати план"); shot(page, "08_gates_plan")
    page.click("text=Застосувати план"); page.wait_for_load_state(); check(page, "Гейти призначено")
    shot(page, "09_gates_applied")
    page.goto(BASE + "dispatch.php?date=2026-12-08&dir=DEP")
    if "Конфлікти гейтів" in page.content():
        problems.append(("conflict not fixed", page.url))
    # зміна статусу рейсу PS701 -> посадка
    row = page.locator("tr", has_text="PS701")
    row.locator("select[name=status]").select_option("BOARDING")
    row.locator("button").click(); page.wait_for_load_state(); check(page, "Рейс оновлено")
    shot(page, "10_dispatch_updated")
    # тригер: завеликий літак на гейт A6 (категорія B) - рейс TK444
    page.goto(BASE + "dispatch.php?date=2026-12-09&dir=DEP")
    row = page.locator("tr", has_text="TK444")
    row.locator("select[name=gate_id]").select_option(label="A6 (≤B)")
    row.locator("button").click(); page.wait_for_load_state(); check(page, "завелике")
    shot(page, "11_trigger_gate_size", False)
    # формування плану з розкладу на нову дату
    page.goto(BASE + "dispatch.php?date=2026-12-20&dir=DEP")
    page.click("text=Сформувати план з розкладу"); page.wait_for_load_state(); check(page, "сформовано")
    shot(page, "12_generate_day")
    # реєстрація пасажира
    page.goto(BASE + "checkin.php?date=2026-12-08&q=KOVAL"); check(page, "Зареєструвати")
    row0 = page.locator("tr", has=page.locator("input[name=seat]")).first
    flt = row0.locator("td").nth(3).inner_text()
    form = row0.locator("form")
    form.locator("input[name=seat]").fill("30F"); form.locator("input[name=baggage_kg]").fill("20")
    form.locator("button").click(); page.wait_for_load_state(); check(page, "Пасажира зареєстровано")
    shot(page, "13_checkin")
    # те саме місце іншому пасажиру того самого рейсу -> UNIQUE
    page.goto(BASE + "checkin.php?date=2026-12-08&q=K")
    rows = page.locator("tr", has=page.locator("input[name=seat]"))
    flights = [rows.nth(i).locator("td").nth(3).inner_text() for i in range(rows.count())]
    dup = next(f for f in flights if flights.count(f) >= 2)
    for expect in ("Пасажира зареєстровано", "уже зайняте"):
        page.locator("tr", has_text=dup).filter(has=page.locator("input[name=seat]")).first.locator("input[name=seat]").fill("31A")
        page.locator("tr", has_text=dup).filter(has=page.locator("input[name=seat]")).first.locator("button").click()
        page.wait_for_load_state(); check(page, expect)
    # POST без CSRF-токена -> 400
    r = page.request.post(BASE + "dispatch.php", form={"action": "generate", "date": "2026-12-21", "dir": "DEP"})
    if r.status != 400:
        problems.append(("csrf not enforced", r.status))
    CHECKS.append("csrf")
    # звіти
    page.goto(BASE + "reports.php?type=punctuality&from=2026-12-01&to=2026-12-07"); check(page, "OTP-15"); shot(page, "14_report_punct")
    page.goto(BASE + "reports.php?type=load&date=2026-12-09"); check(page, "7W121"); shot(page, "15_report_load")
    page.goto(BASE + "reports.php?type=gates&date=2026-12-07"); check(page, "B1"); shot(page, "16_report_gates")
    page.goto(BASE + "reports.php?type=pax&from=2026-12-01&to=2026-12-07"); check(page, "УСЬОГО"); shot(page, "17_report_pax")
    with page.expect_download() as dl:
        page.click("button[name=csv]")
    if "report_pax" not in dl.value.suggested_filename:
        problems.append(("csv", dl.value.suggested_filename))
    page.goto(BASE + "admin.php"); check(page, "Недостатньо прав")
    page.click("text=Вийти"); page.wait_for_load_state()

    # ---- адміністратор ----
    login(page, "admin", "Admin#2026")
    page.goto(BASE + "admin.php?t=airport"); check(page, "Варшава"); shot(page, "18_admin_list")
    page.goto(BASE + "admin.php?t=airport&new=1")
    page.fill("input[name=iata_code]", "gdn"); page.fill("input[name=name]", "Gdańsk Lech Wałęsa Airport")
    page.fill("input[name=city]", "Гданськ"); page.fill("input[name=country]", "Польща")
    shot(page, "19_admin_form", False)
    page.click("text=Зберегти"); page.wait_for_load_state(); check(page, "Запис додано")
    # дубль коду -> помилка унікальності
    page.goto(BASE + "admin.php?t=airport&new=1")
    page.fill("input[name=iata_code]", "GDN"); page.fill("input[name=name]", "X"); page.fill("input[name=city]", "X"); page.fill("input[name=country]", "X")
    page.click("text=Зберегти"); page.wait_for_load_state(); check(page, "уже існує"); shot(page, "20_admin_duplicate", False)
    # некоректний формат
    page.goto(BASE + "admin.php?t=airport&new=1")
    page.fill("input[name=iata_code]", "G1"); page.fill("input[name=name]", "X"); page.fill("input[name=city]", "X"); page.fill("input[name=country]", "X")
    page.click("text=Зберегти"); page.wait_for_load_state(); check(page, "3 латинські літери")
    # пошук + видалення
    page.goto(BASE + "admin.php?t=airport&q=Гданськ"); check(page, "GDN")
    page.locator("tr", has_text="GDN").locator("button.danger").click(); page.wait_for_load_state(); check(page, "Запис видалено")
    # видалення авіакомпанії з рейсами -> 1451
    page.goto(BASE + "admin.php?t=airline&q=PS")
    page.locator("tr", has_text="Ukraine International").locator("button.danger").click(); page.wait_for_load_state()
    check(page, "посилаються інші дані"); shot(page, "21_admin_fk_error", False)
    # фільтр і сортування
    page.goto(BASE + "admin.php?t=flight&f%5Bdirection%5D=ARR&sort=sched_time&dir=desc"); check(page, "PS502"); shot(page, "22_admin_filter_sort")
    page.goto(BASE + "admin.php?t=passenger&q=KOVAL"); check(page, "KOVAL")
    page.goto(BASE + "admin.php?t=ticket"); check(page, "№ квитка")
    page.goto(BASE + "admin.php?t=app_user"); check(page, "dispatcher"); shot(page, "23_admin_users")
    page.goto(BASE + "schedule.php"); check(page, "PS701"); shot(page, "24_schedule")
    page.goto(BASE + "checkin.php?date=2026-12-08&q=K"); check(page, "Паспорт")
    if re.search(r"<td>[A-Z]{2}\*+\d\d</td>", page.content()):
        problems.append(("admin sees masked passport", page.url))
    page.goto(BASE + "audit.php"); check(page, "GATE_AUTO"); shot(page, "25_audit")
    b.close()

# масковані паспорти для диспетчера перевіримо окремо
with sync_playwright() as p:
    b = p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--lang=uk-UA"], env={"LANGUAGE": "uk", "LANG": "uk_UA.UTF-8", "PATH": "/usr/bin:/bin"})
    page = b.new_page(viewport={"width": 1366, "height": 800})
    login(page, "dispatcher", "Disp#2026")
    page.goto(BASE + "checkin.php?date=2026-12-08&q=KOVAL")
    if not re.search(r"<td>[A-Z]{2}\*+\d\d</td>", page.content()):
        problems.append(("dispatcher passport not masked", page.url))
    shot(page, "13b_checkin_masked")
    # блокування після 5 невдалих спроб
    page.click("text=Вийти")
    for _ in range(5):
        login(page, "dispatcher2", "bad")
    login(page, "dispatcher2", "Disp2#2026")
    check(page, "заблоковано"); shot(page, "26_login_locked", False)
    b.close()

print("CHECKS:", len(CHECKS)); print("PROBLEMS:", problems if problems else "none")
