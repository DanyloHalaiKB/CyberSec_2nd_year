-- =====================================================================
-- Курсова робота, варіант 7 «Інформаційно-довідникова підсистема аеропорту»
-- Скрипт 4. Запити вибірки: з кожної таблиці, сортування, пошук,
--           фільтрація та «найцікавіші» аналітичні запити (Q1-Q9)
-- =====================================================================

SET NAMES utf8mb4;
USE airport_db;

-- =====================================================================
-- 4.1. Вибірка з кожної таблиці (великі таблиці - з обмеженням LIMIT)
-- =====================================================================
SELECT * FROM airline        ORDER BY iata_code;
SELECT * FROM aircraft_model ORDER BY size_category, seat_capacity;
SELECT * FROM aircraft       ORDER BY reg_number;
SELECT * FROM airport        ORDER BY country, city;
SELECT * FROM terminal;
SELECT * FROM gate           ORDER BY gate_code;
SELECT * FROM flight         ORDER BY direction, sched_time;
SELECT * FROM flight_day     ORDER BY flight_id, day_of_week LIMIT 20;
SELECT * FROM flight_instance WHERE flight_date = '2026-12-08' ORDER BY instance_id;
SELECT * FROM passenger      ORDER BY last_name, first_name LIMIT 10;
SELECT * FROM ticket         ORDER BY ticket_id LIMIT 10;
SELECT user_id, login, full_name, role, is_active, created_at FROM app_user;  -- без хешів паролів
SELECT * FROM audit_log      ORDER BY created_at DESC LIMIT 10;

-- =====================================================================
-- 4.2. Сортування, пошук і фільтрація (так само працюють сторінки сайту)
-- =====================================================================

-- Сортування за кількома полями: моделі ПС за спаданням місткості, потім за назвою
SELECT manufacturer, model_name, seat_capacity, size_category
FROM aircraft_model
ORDER BY seat_capacity DESC, model_name ASC;

-- Пошук рейсу за частиною назви міста (LIKE) і напрямом
SELECT f.flight_number, f.direction, ap.city, ap.iata_code, f.sched_time
FROM flight f
JOIN airport ap ON ap.airport_id = f.airport_id
WHERE ap.city LIKE 'В%' AND f.direction = 'DEP'
ORDER BY f.sched_time;

-- Фільтрація: рейси, що виконуються по вівторках (день 2), у часовому вікні
SELECT f.flight_number, f.direction, f.sched_time
FROM flight f
JOIN flight_day fd ON fd.flight_id = f.flight_id
WHERE fd.day_of_week = 2
  AND f.sched_time BETWEEN '06:00:00' AND '12:00:00'
ORDER BY f.sched_time;

-- Пошук пасажира за прізвищем (масковані дані - так бачить диспетчер)
SELECT * FROM v_passenger_masked WHERE last_name LIKE 'KOVAL%' ORDER BY first_name;

-- Борти, старші за 15 років на 2026 рік
SELECT reg_number, built_year, 2026 - built_year AS age
FROM aircraft
WHERE built_year <= 2026 - 15
ORDER BY built_year;

-- =====================================================================
-- 4.3. «Найцікавіші» запити, які реалізує система
-- =====================================================================

-- Q1. Табло вильотів на дату (з'єднання 6 таблиць через представлення v_board).
--     Показуємо очікуваний час, якщо рейс затримано, і гейт з терміналом.
SELECT TIME_FORMAT(sched_dt, '%H:%i')                AS `Час`,
       flight_number                                 AS `Рейс`,
       CONCAT(city, ' (', airport_code, ')')         AS `Напрямок`,
       airline_name                                  AS `Авіакомпанія`,
       IFNULL(TIME_FORMAT(est_time, '%H:%i'), '')    AS `Очікується`,
       IFNULL(CONCAT(terminal_code, '-', gate_code), '-') AS `Гейт`,
       status                                        AS `Статус`
FROM v_board
WHERE flight_date = '2026-12-08' AND direction = 'DEP'
ORDER BY sched_dt;

-- Q2. Рейтинг пунктуальності авіакомпаній за тиждень (GROUP BY + віконна
--     функція RANK). OTP-15 - частка рейсів із затримкою не більше 15 хв.
CALL sp_airline_punctuality('2026-12-01', '2026-12-07');

-- Q3. Виконання рейсів із завантаженістю вищою за середню (підзапит у WHERE)
SELECT flight_date, flight_number, direction, sold, seat_capacity, load_pct
FROM v_load
WHERE load_pct > (SELECT AVG(load_pct) FROM v_load)
ORDER BY load_pct DESC
LIMIT 10;

-- Q4. Які активні гейти можуть прийняти ПС категорії D
--     у проміжку 08.12.2026 16:30-17:30 (NOT EXISTS + перетин інтервалів)?
SELECT g.gate_code, g.max_size, t.terminal_name
FROM gate g
JOIN terminal t ON t.terminal_id = g.terminal_id
WHERE g.is_active
  AND g.max_size >= 'D'
  AND NOT EXISTS (SELECT 1 FROM v_instance_window w
                   WHERE w.gate_id = g.gate_id
                     AND w.status <> 'CANCELLED'
                     AND w.occ_start < '2026-12-08 17:30:00'
                     AND '2026-12-08 16:30:00' < w.occ_end)
ORDER BY g.max_size, g.gate_code;

-- Q5. Конфлікти гейтів: два рейси одночасно на одному гейті
--     (самоз'єднання представлення v_instance_window)
SELECT * FROM v_gate_conflicts ORDER BY flight_date, gate_code;

-- Q6. Пасажиропотік (продані квитки) за країнами й містами з підсумками (WITH ROLLUP)
SELECT IFNULL(ap.country, 'УСЬОГО')       AS country,
       IFNULL(ap.city, '- разом -')       AS city,
       COUNT(tk.ticket_id)                AS tickets,
       SUM(tk.price)                      AS revenue_eur
FROM ticket tk
JOIN flight_instance fi ON fi.instance_id = tk.instance_id
JOIN flight f           ON f.flight_id    = fi.flight_id
JOIN airport ap         ON ap.airport_id  = f.airport_id
WHERE fi.flight_date BETWEEN '2026-12-01' AND '2026-12-07'
GROUP BY ap.country, ap.city WITH ROLLUP;

-- Q7. Для кожної авіакомпанії - 2 найзавантаженіші виконання рейсів
--     (CTE + віконна функція ROW_NUMBER з PARTITION BY)
WITH ranked AS (
    SELECT al.name AS airline, l.flight_number, l.flight_date, l.load_pct,
           ROW_NUMBER() OVER (PARTITION BY al.airline_id ORDER BY l.load_pct DESC) AS rn
    FROM v_load l
    JOIN flight f   ON f.flight_number = l.flight_number
    JOIN airline al ON al.airline_id   = f.airline_id
)
SELECT airline, flight_number, flight_date, load_pct
FROM ranked
WHERE rn <= 2
ORDER BY airline, rn;

-- Q8. Найактивніші пасажири: 8 і більше перельотів за два тижні (HAVING)
SELECT p.last_name, p.first_name, COUNT(*) AS trips,
       SUM(f.direction = 'DEP') AS departures, SUM(f.direction = 'ARR') AS arrivals
FROM passenger p
JOIN ticket tk          ON tk.passenger_id = p.passenger_id
JOIN flight_instance fi ON fi.instance_id  = tk.instance_id
JOIN flight f           ON f.flight_id     = fi.flight_id
GROUP BY p.passenger_id, p.last_name, p.first_name
HAVING COUNT(*) >= 8
ORDER BY trips DESC, p.last_name
LIMIT 10;

-- Q9. Завантаженість гейтів за день: скільки хвилин кожен гейт зайнятий
--     (сума тривалостей інтервалів; LEFT JOIN - щоб показати й порожні гейти)
SELECT g.gate_code, g.max_size, g.is_active,
       COUNT(w.instance_id)                                   AS flights,
       IFNULL(SUM(TIMESTAMPDIFF(MINUTE, w.occ_start, w.occ_end)), 0) AS busy_min,
       ROUND(100 * IFNULL(SUM(TIMESTAMPDIFF(MINUTE, w.occ_start, w.occ_end)), 0) / (18 * 60), 1)
                                                              AS busy_pct_of_18h
FROM gate g
LEFT JOIN v_instance_window w
       ON w.gate_id = g.gate_id AND w.flight_date = '2026-12-07' AND w.status <> 'CANCELLED'
GROUP BY g.gate_id, g.gate_code, g.max_size, g.is_active
ORDER BY g.gate_code;
