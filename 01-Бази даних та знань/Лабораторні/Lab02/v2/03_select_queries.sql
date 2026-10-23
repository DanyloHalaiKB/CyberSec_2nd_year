-- =====================================================================
-- Лабораторна №2, варіант 7 (v2). Скрипт 3: вибірка даних (п. 2.4)
-- + приклади запитів із розд. 1.5 методички + перевірка обмежень
-- цілісності з Лабораторної №1 (а), (б), (в).
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_v2;

-- ---- 2.4. Вибірка з кожної з 11 таблиць ----------------------------
SELECT * FROM unit;
SELECT * FROM patrol_officer;
SELECT * FROM car_model;
SELECT * FROM vehicle;
SELECT * FROM shift;
SELECT * FROM shift_crew;
SELECT * FROM call_category;
SELECT * FROM incident_call;
SELECT * FROM article;
SELECT * FROM offender;
SELECT * FROM protocol;

-- ---- Службові команди (розд. 1.2, 1.4) ------------------------------
SELECT VERSION(), CURRENT_DATE;
SELECT DATABASE();
SHOW TABLES;

-- ---- 1.5.1-1.5.2 Максимум і рядок із максимумом --------------------
SELECT MAX(fine_amount) AS max_fine FROM protocol;

SELECT protocol_id, form_number, fine_amount
FROM protocol
WHERE fine_amount = (SELECT MAX(fine_amount) FROM protocol);

SELECT protocol_id, form_number, fine_amount
FROM protocol
ORDER BY fine_amount DESC
LIMIT 1;

-- ---- 1.5.3 З'єднання за зовнішніми ключами --------------------------
-- Протоколи з іменами порушника, патрульного та назвою статті
SELECT p.form_number, p.drawn_dt, o.full_name AS offender,
       CONCAT(a.code, ' ст. ', a.article_number) AS article,
       p.fine_amount, p.review_status, po.full_name AS officer
FROM protocol p
JOIN offender o        ON o.offender_id = p.offender_id
JOIN article a         ON a.article_id  = p.article_id
JOIN patrol_officer po ON po.officer_id = p.officer_id
ORDER BY p.protocol_id;

-- Склад нарядів: наряд, автомобіль (з маркою), патрульні й ролі
SELECT s.shift_id, s.start_dt, v.plate_number,
       CONCAT(m.brand, ' ', m.model_name) AS car,
       po.full_name, sc.crew_role
FROM shift s
JOIN vehicle v         ON v.vehicle_id = s.vehicle_id
JOIN car_model m       ON m.model_id   = v.model_id
JOIN shift_crew sc     ON sc.shift_id  = s.shift_id
JOIN patrol_officer po ON po.officer_id = sc.officer_id
ORDER BY s.shift_id, sc.crew_role;

-- Підрозділи та їх командири. LEFT JOIN залишає підрозділ №5 (командира немає)
SELECT u.unit_id, u.unit_name, o.full_name AS commander
FROM unit u
LEFT JOIN patrol_officer o ON o.officer_id = u.commander_id
ORDER BY u.unit_id;

-- ---- NULL: порівняння лише через IS NULL, а не "= NULL" -------------
SELECT call_id, address, description
FROM incident_call
WHERE shift_id IS NULL;

-- ---- Агрегація: GROUP BY, HAVING -----------------------------------
-- Час реагування (хв) за категоріями. Виклики без прибуття (NULL) AVG ігнорує
SELECT c.category_name, COUNT(*) AS calls_cnt,
       AVG(TIMESTAMPDIFF(MINUTE, ic.received_dt, ic.arrived_dt)) AS avg_response_min
FROM incident_call ic
JOIN call_category c ON c.category_id = ic.category_id
GROUP BY c.category_name
ORDER BY calls_cnt DESC, c.category_name;

-- Підрозділи, що мають більше одного автомобіля (умова на групу — HAVING)
SELECT u.unit_name, COUNT(*) AS cars
FROM vehicle v
JOIN unit u ON u.unit_id = v.unit_id
GROUP BY u.unit_name
HAVING COUNT(*) > 1;

-- ---- Перевірка обмежень з Лабораторної №1: усі запити мають дати 0 рядків
-- (а) патрульний, що склав протокол, входив до складу наряду цього виклику
SELECT p.protocol_id
FROM protocol p
JOIN incident_call c ON c.call_id = p.call_id
LEFT JOIN shift_crew sc ON sc.shift_id = c.shift_id AND sc.officer_id = p.officer_id
WHERE sc.crew_id IS NULL;

-- (б) сума штрафу лежить між мінімальним і максимальним штрафом статті
SELECT p.protocol_id, p.fine_amount, a.fine_min, a.fine_max
FROM protocol p
JOIN article a ON a.article_id = p.article_id
WHERE p.fine_amount NOT BETWEEN a.fine_min AND a.fine_max;

-- (в) у кожному наряді рівно один патрульний із роллю "старший"
SELECT s.shift_id, SUM(sc.crew_role = 'старший') AS seniors
FROM shift s
LEFT JOIN shift_crew sc ON sc.shift_id = s.shift_id
GROUP BY s.shift_id
HAVING SUM(sc.crew_role = 'старший') <> 1 OR SUM(sc.crew_role = 'старший') IS NULL;
