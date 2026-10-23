-- =====================================================================
-- Лабораторна №2, варіант 7 (v4). Скрипт 6: пп. 2.4-2.6 оновленої методички.
--   2.4  запити до однієї таблиці (patrol_officer) з WHERE, AND/OR/NOT,
--        LIKE, IN, BETWEEN, ORDER BY, LIMIT (розд. 1.3.4, 1.6 методички);
--   2.5  додавання (INSERT), оновлення (UPDATE) і вилучення (DELETE);
--   2.6  вибірка з кількох взаємопов'язаних таблиць за умовою WHERE.
-- Запускати після 01 і 02 (БД patrol_police_v3 має містити дані).
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_v3;

-- ---------------------------------------------------------------------
-- 2.4. Індивідуальні запити до однієї таблиці: patrol_officer
-- ---------------------------------------------------------------------
-- 1) Вибір окремих стовпців
SELECT full_name, rank_name, unit_id FROM patrol_officer;

-- 2) WHERE: патрульні підрозділу №1
SELECT officer_id, full_name, rank_name FROM patrol_officer WHERE unit_id = 1;

-- 3) AND: лейтенанти підрозділу №1
SELECT full_name, rank_name FROM patrol_officer
WHERE unit_id = 1 AND rank_name = 'лейтенант поліції';

-- 4) OR: підрозділ №2 або №3
SELECT full_name, unit_id FROM patrol_officer WHERE unit_id = 2 OR unit_id = 3;

-- 5) NOT: усі, окрім підрозділу №1
SELECT full_name, unit_id FROM patrol_officer WHERE NOT unit_id = 1;

-- 6) LIKE: прізвище починається на «К» (кирилична літера К)
SELECT full_name FROM patrol_officer WHERE full_name LIKE 'К%';

-- 7) LIKE: у званні є слово «лейтенант» у будь-якій позиції
SELECT full_name, rank_name FROM patrol_officer WHERE rank_name LIKE '%лейтенант%';

-- 8) IN: список підрозділів
SELECT full_name, unit_id FROM patrol_officer WHERE unit_id IN (1, 4, 5);

-- 9) BETWEEN: народжені у 1990-1995 роках (кінці діапазону включно)
SELECT full_name, birth_date FROM patrol_officer
WHERE birth_date BETWEEN '1990-01-01' AND '1995-12-31';

-- 10) IS NULL: патрульні без телефону
SELECT full_name, phone FROM patrol_officer WHERE phone IS NULL;

-- 11) ORDER BY + LIMIT: троє наймолодших
SELECT full_name, birth_date FROM patrol_officer ORDER BY birth_date DESC LIMIT 3;

-- 12) Формат дати: MySQL зберігає і виводить дату як РРРР-ММ-ДД;
--     потрібний вигляд задають під час запиту функцією DATE_FORMAT
SELECT full_name, birth_date, DATE_FORMAT(birth_date, '%d.%m.%Y') AS birth_ua
FROM patrol_officer ORDER BY birth_date LIMIT 3;

-- 13) Перевірка локалі назв місяців і поточного часу сервера
SHOW VARIABLES LIKE 'lc_time_names';
SELECT NOW();

-- ---------------------------------------------------------------------
-- 2.5. Індивідуальні завдання для ОДНІЄЇ таблиці (patrol_officer):
--      А) додавання кортежу, Б) видалення кортежу,
--      Б') зміна значення поля з назвою (ПІБ) для одного кортежу
-- ---------------------------------------------------------------------
-- Стан до змін
SELECT officer_id, badge_number, full_name, phone FROM patrol_officer ORDER BY officer_id;

-- А) INSERT: рекомендований синтаксис (з переліком стовпців)
INSERT INTO patrol_officer (badge_number, full_name, rank_name, birth_date, phone, unit_id)
VALUES ('TST-9001', 'Тестовий Іван Петрович', 'сержант поліції', '1999-09-09', NULL, 2);

-- А') INSERT: скорочений синтаксис (без переліку стовпців; значення у порядку стовпців,
-- NULL для AUTO_INCREMENT і для відсутнього телефону)
INSERT INTO patrol_officer
VALUES (NULL, 'TST-9002', 'Тестова Олена Іванівна', 'лейтенант поліції', '2000-02-02', NULL, 3);

SELECT officer_id, badge_number, full_name, unit_id FROM patrol_officer WHERE badge_number LIKE 'TST-%';

-- Б') UPDATE: змінити поле з назвою (ПІБ) для одного кортежу
UPDATE patrol_officer SET full_name = 'Тестовий Іван Іванович (змінено)' WHERE badge_number = 'TST-9001';
SELECT officer_id, badge_number, full_name FROM patrol_officer WHERE badge_number = 'TST-9001';

-- UPDATE (за довільним критерієм): вносимо телефон патрульного SM-5001
UPDATE patrol_officer SET phone = '+380671110006' WHERE badge_number = 'SM-5001';
SELECT badge_number, full_name, phone FROM patrol_officer WHERE badge_number = 'SM-5001';

-- UPDATE іншої таблиці: зміна статусу розгляду документа
UPDATE legal_document SET review_status = 'на розгляді' WHERE doc_id = 1;
SELECT doc_id, form_number, review_status FROM legal_document WHERE doc_id = 1;
-- повертаємо початкове значення
UPDATE legal_document SET review_status = 'складено' WHERE doc_id = 1;

-- Б) DELETE: вилучаємо тестові кортежі (на них ніхто не посилається)
DELETE FROM patrol_officer WHERE badge_number LIKE 'TST-%';
SELECT officer_id, badge_number, full_name FROM patrol_officer ORDER BY officer_id;

-- ---------------------------------------------------------------------
-- 2.6 (В). Вибірка з 2-5 взаємопов'язаних таблиць: зв'язки в умові WHERE
--      (синтаксис «FROM таблиця1, таблиця2 WHERE ...» з розд. 1.3.4 методички)
-- ---------------------------------------------------------------------
-- 1) Склад наряду: наряд - автомобіль - патрульний (4 таблиці)
SELECT s.shift_id, s.call_sign, pc.plate_number, po.full_name, sc.crew_role
FROM shift s, police_car pc, shift_crew sc, patrol_officer po
WHERE s.car_id = pc.car_id
  AND sc.shift_id = s.shift_id
  AND sc.officer_id = po.officer_id
ORDER BY s.shift_id, sc.crew_role;

-- 2) Події з типом, підставою і позивним наряду (4 таблиці)
SELECT i.incident_id, i.event_dt, et.type_name AS actual_type,
       rb.basis_name, s.call_sign
FROM incident i, event_type et, response_basis rb, shift s
WHERE i.actual_type_id = et.type_id
  AND i.basis_id = rb.basis_id
  AND i.shift_id = s.shift_id
ORDER BY i.event_dt;

-- 3) Учасники подій: особа, роль, подія (3 таблиці) + додаткова умова
SELECT p.full_name, pa.participant_role, i.incident_id, i.place
FROM participant pa, person p, incident i
WHERE pa.person_id = p.person_id
  AND pa.incident_id = i.incident_id
  AND pa.participant_role IN ('водій', 'порушник')
ORDER BY i.incident_id;

-- 4) Протоколи і постанови, складені за статтями підвідомчості поліції (5 таблиць)
SELECT d.form_number, d.doc_kind, p.full_name AS person, a.article_number,
       a.part, po.full_name AS officer
FROM legal_document d, participant pa, person p, article a, patrol_officer po
WHERE d.participant_id = pa.participant_id
  AND pa.person_id = p.person_id
  AND d.article_id = a.article_id
  AND d.officer_id = po.officer_id
  AND a.jurisdiction = 'поліція'
ORDER BY d.doc_id;

-- 5) Призначені штрафи більше 500 грн (4 таблиці)
SELECT d.form_number, p.full_name, pt.penalty_name, ip.penalty_size, ip.execution_status
FROM imposed_penalty ip, legal_document d, penalty_type pt, participant pa, person p
WHERE ip.doc_id = d.doc_id
  AND ip.penalty_type_id = pt.penalty_type_id
  AND d.participant_id = pa.participant_id
  AND pa.person_id = p.person_id
  AND pt.penalty_name = 'Штраф'
  AND ip.penalty_size > 500;

-- 6) Службові автомобілі підрозділу «Львів» за назвою підрозділу і моделлю (3 таблиці, LIKE)
SELECT u.unit_name, pc.plate_number, vm.brand, vm.model_name
FROM unit u, police_car pc, vehicle_model vm
WHERE pc.unit_id = u.unit_id
  AND pc.model_id = vm.model_id
  AND u.unit_name LIKE '%Львів%';
