-- =====================================================================
-- Курсова робота, варіант 7 «Інформаційно-довідникова підсистема аеропорту»
-- Скрипт 6. Додавання, зміна, видалення даних і демонстрація цілісності
-- Частина Б навмисно викликає помилки: так перевіряємо, що БД
-- сама не дає записати некоректні дані. У консолі mysql (SOURCE)
-- виконання після помилки продовжується.
-- =====================================================================

SET NAMES utf8mb4;
USE airport_db;

-- =====================================================================
-- А. Додавання, зміна та видалення (INSERT / UPDATE / DELETE)
-- =====================================================================

-- А1. Новий напрямок: аеропорт Гданськ і рейс туди по середах і суботах
INSERT INTO airport (iata_code, name, city, country)
VALUES ('GDN', 'Gdańsk Lech Wałęsa Airport', 'Гданськ', 'Польща');

INSERT INTO flight (flight_number, airline_id, direction, airport_id, sched_time,
                    duration_min, valid_from, valid_to)
SELECT 'LO3911', al.airline_id, 'DEP', ap.airport_id, '11:05:00', 75, '2026-12-01', '2027-03-27'
FROM airline al, airport ap
WHERE al.iata_code = 'LO' AND ap.iata_code = 'GDN';

INSERT INTO flight_day (flight_id, day_of_week)
SELECT flight_id, d.dow
FROM flight, (SELECT 3 AS dow UNION ALL SELECT 6) AS d
WHERE flight_number = 'LO3911';

SELECT f.flight_number, ap.city, f.sched_time,
       GROUP_CONCAT(fd.day_of_week ORDER BY fd.day_of_week) AS days
FROM flight f
JOIN airport ap    ON ap.airport_id = f.airport_id
JOIN flight_day fd ON fd.flight_id  = f.flight_id
WHERE f.flight_number = 'LO3911'
GROUP BY f.flight_id, f.flight_number, ap.city, f.sched_time;

-- А2. Автоматизація: сформувати добовий план на 16.12.2026 (середа)
CALL sp_generate_day('2026-12-16');
SELECT fi.flight_date, f.flight_number, fi.status, fi.aircraft_id
FROM flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
WHERE fi.flight_date = '2026-12-16'
ORDER BY f.sched_time;

-- А3. Зміна: рейс TK443 08.12 затримується - диспетчер змінює очікуваний час.
--     Тригер trg_instance_au сам запише зміну в журнал аудиту.
SET @app_user_id = 2;   -- так робить веб-застосунок після входу диспетчера
UPDATE flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
SET fi.est_time = '2026-12-08 15:20:00', fi.remark = 'Пізнє прибуття літака'
WHERE f.flight_number = 'TK443' AND fi.flight_date = '2026-12-08';
SELECT log_id, user_id, action, record_id, details FROM audit_log ORDER BY log_id DESC LIMIT 1;

-- А4. Зміна довідника: гейт A4 повернули з ремонту
UPDATE gate SET is_active = TRUE WHERE gate_code = 'A4';
SELECT gate_code, max_size, is_active FROM gate WHERE gate_code = 'A4';

-- А5. Видалення: рейс LO3911 скасували ще до виконання.
--     Спершу видаляємо добові рядки, які процедура встигла створити,
--     дні виконання видаляться каскадно (ON DELETE CASCADE).
DELETE fi FROM flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
WHERE f.flight_number = 'LO3911';
DELETE FROM flight WHERE flight_number = 'LO3911';
SELECT COUNT(*) AS days_left
FROM flight_day fd LEFT JOIN flight f ON f.flight_id = fd.flight_id
WHERE f.flight_id IS NULL;                -- 0: «осиротілих» днів не лишилося
DELETE FROM airport WHERE iata_code = 'GDN';
UPDATE gate SET is_active = FALSE WHERE gate_code = 'A4';   -- повертаємо як було

-- =====================================================================
-- Б. Демонстрація обмежень цілісності (очікуємо помилки)
-- =====================================================================

-- Б1. ERROR 1062: дублікат альтернативного ключа (код IATA авіакомпанії)
INSERT INTO airline (iata_code, name, country) VALUES ('PS', 'Fake Airline', 'Україна');

-- Б2. ERROR 3819: порушення CHECK (некоректний номер рейсу)
INSERT INTO flight (flight_number, airline_id, direction, airport_id, sched_time,
                    duration_min, valid_from, valid_to)
VALUES ('PS-1', 1, 'DEP', 1, '10:00:00', 60, '2026-12-01', '2027-03-27');

-- Б3. ERROR 1452: зовнішній ключ на неіснуючий аеропорт
INSERT INTO flight (flight_number, airline_id, direction, airport_id, sched_time,
                    duration_min, valid_from, valid_to)
VALUES ('PS999', 1, 'DEP', 999, '10:00:00', 60, '2026-12-01', '2027-03-27');

-- Б4. ERROR 1451: не можна видалити авіакомпанію, у якої є рейси
DELETE FROM airline WHERE iata_code = 'PS';

-- Б5. ERROR 1644 (тригер): Boeing 787-9 (категорія E) не стане на гейт A6 (категорія B)
UPDATE flight_instance fi
JOIN flight f ON f.flight_id = fi.flight_id
JOIN gate g ON g.gate_code = 'A6'
SET fi.gate_id = g.gate_id
WHERE f.flight_number = 'TK444' AND fi.flight_date = '2026-12-09';

-- Б6. ERROR 1644 (тригер): статус «приземлився» для рейсу на виліт
UPDATE flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
SET fi.status = 'LANDED'
WHERE f.flight_number = 'PS701' AND fi.flight_date = '2026-12-09';

-- Б7. ERROR 1644 (тригер): на 7W121 09.12 продано всі 50 місць ERJ-145
INSERT INTO ticket (ticket_number, passenger_id, instance_id, price)
SELECT '5669999999999', 1, fi.instance_id, 99.00
FROM flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
WHERE f.flight_number = '7W121' AND fi.flight_date = '2026-12-09';

-- Б8. ERROR 1644 (тригер): квиток на вже виконаний рейс
INSERT INTO ticket (ticket_number, passenger_id, instance_id, price)
SELECT '5669999999998', 1, fi.instance_id, 99.00
FROM flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
WHERE f.flight_number = 'PS701' AND fi.flight_date = '2026-12-02';

-- Перевірка: після всіх спроб дані не змінилися
SELECT (SELECT COUNT(*) FROM airline) AS airlines,
       (SELECT COUNT(*) FROM flight)  AS flights,
       (SELECT COUNT(*) FROM ticket)  AS tickets;
