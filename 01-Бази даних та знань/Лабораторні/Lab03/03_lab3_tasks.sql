-- =====================================================================
-- Лабораторна №3, варіант 7. Скрипт 3: завдання 1-9 методички
-- (групування, HAVING, сортування, з'єднання, ALTER TABLE, VIEW).
-- Предметна область: управління патрульної поліції в області.
-- Основна таблиця для завдань: legal_document (протокол / постанова),
-- пов'язані таблиці: participant, person, incident, article, patrol_officer,
-- imposed_penalty, penalty_type.
-- Запускати після 01_base_schema.sql і 02_base_data.sql.
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_lab3;

-- ---------------------------------------------------------------------
-- Початкові дані: вміст таблиць, з якими працюємо (для звіту)
-- ---------------------------------------------------------------------
SELECT * FROM legal_document;
SELECT * FROM article;
SELECT * FROM imposed_penalty;

-- =====================================================================
-- Завдання 1. Групування за двома полями таблиці
-- Групуємо документи за видом документа і статусом розгляду. Усі поля з
-- SELECT, що не входять до агрегатних функцій, мають бути в GROUP BY.
-- =====================================================================
SELECT doc_kind, review_status
FROM legal_document
GROUP BY doc_kind, review_status;

-- Для порівняння: DISTINCT дає той самий набір рядків без групування
-- (прибирає повтори; на великих таблицях працює повільніше за GROUP BY)
SELECT DISTINCT doc_kind, review_status
FROM legal_document;

-- =====================================================================
-- Завдання 2. Підрахунок кількості записів у групах (COUNT)
-- =====================================================================
-- 2.1 Кількість документів у кожній групі (вид документа + статус)
SELECT doc_kind, review_status, COUNT(*) AS cnt
FROM legal_document
GROUP BY doc_kind, review_status;

-- 2.2 Кількість за одним полем: скільки документів кожного виду
SELECT doc_kind, COUNT(doc_id) AS cnt
FROM legal_document
GROUP BY doc_kind;

-- 2.3 Інші агрегатні функції: стягнення за видом і тим, ким призначено
SELECT ip.penalty_type_id, ip.imposed_by,
       COUNT(*)            AS cnt,
       MIN(ip.penalty_size) AS min_size,
       MAX(ip.penalty_size) AS max_size,
       SUM(ip.penalty_size) AS sum_size,
       ROUND(AVG(ip.penalty_size), 2) AS avg_size
FROM imposed_penalty ip
GROUP BY ip.penalty_type_id, ip.imposed_by;

-- =====================================================================
-- Завдання 3. Додаємо дані, щоб фільтри BETWEEN і LIKE дали непустий
-- результат; додаємо HAVING до запиту із завдання 1; WHERE проти HAVING.
-- =====================================================================
-- 3.0 Додаткові дані: ще три протоколи (за ст. 124 і 173-2 КУпАП) та їх стягнення
INSERT INTO legal_document (doc_kind, form_number, participant_id, officer_id, article_id, drawn_dt, review_status) VALUES
('протокол', 'ААД-000107', 2,  2, 2, '2026-09-20 10:20:00', 'складено'),
('протокол', 'ААД-000108', 6,  7, 2, '2026-09-20 23:40:00', 'на розгляді'),
('протокол', 'ААД-000109', 12, 5, 8, '2026-09-23 21:40:00', 'на розгляді');

INSERT INTO imposed_penalty (doc_id, penalty_type_id, penalty_size, imposed_by, decision_date, execution_status)
SELECT d.doc_id, 3, x.size, 'суд', x.dt, 'очікує виконання'
FROM legal_document d
JOIN (SELECT 'ААД-000107' AS form_number, 850.00 AS size, DATE '2026-10-10' AS dt
      UNION ALL SELECT 'ААД-000108', 850.00, DATE '2026-10-11'
      UNION ALL SELECT 'ААД-000109', 250.00, DATE '2026-10-12') x
  ON x.form_number = d.form_number;

SELECT * FROM legal_document;

-- 3.1 Запит із завдання 1 + HAVING (умова відбору груп; приклад із методички):
--     HAVING review_status = 'на розгляді'
SELECT doc_kind, review_status, COUNT(*) AS cnt
FROM legal_document
GROUP BY doc_kind, review_status
HAVING review_status = 'на розгляді';

-- 3.2 HAVING з агрегатною функцією: лише групи, де більше одного документа
SELECT doc_kind, review_status, COUNT(*) AS cnt
FROM legal_document
GROUP BY doc_kind, review_status
HAVING COUNT(*) > 1;

-- 3.3 Фільтр BETWEEN у WHERE (відбір рядків ДО групування) + HAVING
SELECT doc_kind, review_status, COUNT(*) AS cnt
FROM legal_document
WHERE drawn_dt BETWEEN '2026-09-20 00:00:00' AND '2026-09-21 23:59:59'
GROUP BY doc_kind, review_status
HAVING COUNT(*) >= 2;

-- 3.4 Фільтр LIKE у WHERE з приєднанням таблиці осіб: документи на осіб,
--     прізвище яких починається на «Г» (перегляд за групами)
SELECT p.full_name, COUNT(*) AS cnt
FROM legal_document d
JOIN participant pa ON pa.participant_id = d.participant_id
JOIN person p       ON p.person_id       = pa.person_id
WHERE p.full_name LIKE 'Г%'
GROUP BY p.person_id, p.full_name;

-- 3.5 BETWEEN у HAVING: групи зі сумарним розміром штрафу від 500 до 20000
SELECT ip.imposed_by, SUM(ip.penalty_size) AS sum_size
FROM imposed_penalty ip
WHERE ip.penalty_type_id = 3
GROUP BY ip.imposed_by
HAVING SUM(ip.penalty_size) BETWEEN 500 AND 20000;

-- 3.6 Різниця WHERE і HAVING.
--     (а) WHERE працює ДО групування: відкидає рядки, потім рахуємо групи.
SELECT doc_kind, COUNT(*) AS cnt
FROM legal_document
WHERE review_status = 'на розгляді'
GROUP BY doc_kind;

--     (б) HAVING працює ПІСЛЯ групування: спочатку формуються всі групи,
--         потім відкидаються непотрібні. Результат тут той самий, але для
--         умови на непохідне поле WHERE ефективніший (менше рядків групується).
SELECT doc_kind, review_status, COUNT(*) AS cnt
FROM legal_document
GROUP BY doc_kind, review_status
HAVING review_status = 'на розгляді';

--     (в) Умову на агрегатну функцію можна задати ЛИШЕ в HAVING;
--         у WHERE запит не виконається (помилка 1111 Invalid use of group function).
SELECT doc_kind, COUNT(*) AS cnt
FROM legal_document
GROUP BY doc_kind
HAVING COUNT(*) > 4;

-- =====================================================================
-- Завдання 4. Сортування за двома полями в 1-2 таблицях (ASC і DESC)
-- =====================================================================
-- 4.1 Одна таблиця: за підрозділом (зростання), у підрозділі за датою
--     народження (спадання, тобто молодші першими)
SELECT officer_id, full_name, unit_id, birth_date
FROM patrol_officer
ORDER BY unit_id ASC, birth_date DESC;

-- 4.2 Те саме спадання за одним полем: ORDER BY ... DESC
SELECT doc_id, form_number, drawn_dt
FROM legal_document
ORDER BY doc_id DESC;

-- 4.3 Дві таблиці: документ + стаття; за номером статті (ASC),
--     у межах статті — за часом складання (DESC)
SELECT a.article_number, a.part, d.form_number, d.drawn_dt
FROM legal_document d
JOIN article a ON a.article_id = d.article_id
ORDER BY a.article_number ASC, d.drawn_dt DESC;

-- =====================================================================
-- Завдання 5. З'єднання INNER JOIN, LEFT JOIN, RIGHT JOIN
-- =====================================================================
-- 5.1 INNER JOIN: події, що мають виклик (лише збіги в обох таблицях)
SELECT i.incident_id, c.call_id, c.received_dt, i.event_dt
FROM incident i
INNER JOIN incident_call c ON c.call_id = i.call_id
ORDER BY i.incident_id;

-- 5.2 LEFT JOIN: усі виклики, навіть ті, на які події ще немає (call_id = 5 -> NULL)
SELECT c.call_id, c.address, i.incident_id
FROM incident_call c
LEFT JOIN incident i ON i.call_id = c.call_id
ORDER BY c.call_id;

-- 5.3 LEFT JOIN + IS NULL: лише виклики без події
SELECT c.call_id, c.address
FROM incident_call c
LEFT JOIN incident i ON i.call_id = c.call_id
WHERE i.incident_id IS NULL;

-- 5.4 RIGHT JOIN: усі моделі ТЗ, у тому числі ті, яких немає серед службових авто (NULL)
SELECT pc.plate_number, vm.brand, vm.model_name
FROM police_car pc
RIGHT JOIN vehicle_model vm ON vm.model_id = pc.model_id
ORDER BY vm.model_id;

-- 5.5 RIGHT JOIN + IS NULL: моделі, які не використовуються службовими авто
SELECT vm.model_id, vm.brand, vm.model_name
FROM police_car pc
RIGHT JOIN vehicle_model vm ON vm.model_id = pc.model_id
WHERE pc.car_id IS NULL;

-- 5.6 RIGHT і LEFT взаємозамінні, якщо поміняти таблиці місцями:
--     цей запит повертає той самий результат, що і 5.4
SELECT pc.plate_number, vm.brand, vm.model_name
FROM vehicle_model vm
LEFT JOIN police_car pc ON vm.model_id = pc.model_id
ORDER BY vm.model_id;

-- 5.7 Для ознайомлення: CROSS JOIN (декартів добуток, без умови з'єднання).
--     Кількість комбінацій = кількість рядків першої таблиці x другої.
SELECT COUNT(*) AS combinations
FROM penalty_type pt
CROSS JOIN unit u;

SELECT u.unit_id, pt.penalty_name
FROM unit u
CROSS JOIN penalty_type pt
WHERE u.unit_id <= 2 AND pt.penalty_type_id <= 3;

-- =====================================================================
-- Завдання 6. Додаємо поле «актуальність» (is_actual) до таблиці
-- legal_document; за замовчуванням 1 (актуальний запис)
-- =====================================================================
ALTER TABLE legal_document
    ADD COLUMN is_actual BOOLEAN NOT NULL DEFAULT 1 AFTER review_status;

DESCRIBE legal_document;
SELECT * FROM legal_document;

-- =====================================================================
-- Завдання 7. Подання (VIEW) для цієї таблиці: лише актуальні записи
-- =====================================================================
CREATE VIEW v_document_actual AS
SELECT * FROM legal_document WHERE is_actual = 1;

SELECT * FROM v_document_actual;

-- =====================================================================
-- Завдання 8. Переводимо пару кортежів в актуальність = 0 і показуємо
-- динаміку відображення (таблиця проти подання)
-- =====================================================================
UPDATE legal_document SET is_actual = 0 WHERE doc_id IN (1, 9);

-- таблиця зберігає всі записи (з позначкою актуальності)
SELECT doc_id, form_number, review_status, is_actual FROM legal_document;
-- подання показує лише актуальні
SELECT * FROM v_document_actual;
-- кількість рядків: у таблиці та в поданні
SELECT (SELECT COUNT(*) FROM legal_document) AS in_table,
       (SELECT COUNT(*) FROM v_document_actual) AS in_view;

-- =====================================================================
-- Завдання 9. Подання за власною задачею: перелік документів для
-- публічного перегляду (на сайті/в застосунку), що поєднує кілька таблиць.
-- Приховано службові ключі, адреси, документи особи і посвідчення водія.
-- =====================================================================
CREATE VIEW v_document_public AS
SELECT d.form_number                              AS form_number,
       d.doc_kind                                 AS doc_kind,
       d.drawn_dt                                 AS drawn_dt,
       p.full_name                                AS person,
       CONCAT(a.code, ' ст. ', a.article_number,
              IF(a.part = '—', '', CONCAT(' ч. ', a.part))) AS article,
       a.jurisdiction                             AS jurisdiction,
       o.full_name                                AS officer,
       i.place                                    AS place,
       d.review_status                            AS review_status
FROM legal_document d
JOIN participant pa    ON pa.participant_id = d.participant_id
JOIN person p          ON p.person_id       = pa.person_id
JOIN incident i        ON i.incident_id     = pa.incident_id
JOIN article a         ON a.article_id      = d.article_id
JOIN patrol_officer o  ON o.officer_id      = d.officer_id
WHERE d.is_actual = 1;

SELECT form_number, doc_kind, person, article, jurisdiction, officer, review_status
FROM v_document_public;

-- Ще одне подання: зведення по подіях (є агрегатна функція, тому через
-- нього дані змінювати не можна)
CREATE VIEW v_incident_report AS
SELECT i.incident_id, i.event_dt, et.type_name AS actual_type, b.basis_name,
       s.call_sign, COUNT(pa.participant_id) AS participants
FROM incident i
JOIN event_type et      ON et.type_id  = i.actual_type_id
JOIN response_basis b   ON b.basis_id  = i.basis_id
JOIN shift s            ON s.shift_id  = i.shift_id
LEFT JOIN participant pa ON pa.incident_id = i.incident_id
GROUP BY i.incident_id, i.event_dt, et.type_name, b.basis_name, s.call_sign;

SELECT * FROM v_incident_report ORDER BY incident_id;

-- Список подань у БД і ознака, чи можна змінювати дані через подання
-- (код подання можна переглянути командою SHOW CREATE VIEW імя_подання)
SHOW FULL TABLES WHERE Table_type = 'VIEW';
SELECT table_name, is_updatable
FROM information_schema.VIEWS
WHERE table_schema = DATABASE()
ORDER BY table_name;

-- Доступ до даних через подання (приклад: змінюємо запис через просте подання;
-- змінилася таблиця legal_document). Потім повертаємо.
UPDATE v_document_actual SET review_status = 'оскаржено' WHERE doc_id = 2;
SELECT doc_id, review_status FROM legal_document WHERE doc_id = 2;
UPDATE v_document_actual SET review_status = 'розглянуто' WHERE doc_id = 2;

-- Видалення подання (на прикладі тимчасового)
CREATE VIEW v_tmp AS SELECT * FROM unit;
DROP VIEW v_tmp;
SHOW FULL TABLES WHERE Table_type = 'VIEW';

-- =====================================================================
-- Додатково (розд. 2-3 методички): оптимізація запитів, індекси, ALTER TABLE
-- =====================================================================
-- Оптимізація: кількість учасників для кожної події.
-- (1) корельований підзапит — виконується для кожного рядка зовнішнього запиту
SELECT i.incident_id, i.place,
       (SELECT COUNT(pa.participant_id) FROM participant pa
         WHERE pa.incident_id = i.incident_id) AS cnt
FROM incident i;

-- (2) той самий результат через LEFT JOIN із підзапитом-агрегацією (групування
--     виконується один раз); COALESCE замінює NULL на 0
SELECT i.incident_id, i.place, COALESCE(x.cnt, 0) AS cnt
FROM incident i
LEFT OUTER JOIN (SELECT incident_id, COUNT(*) AS cnt
                 FROM participant GROUP BY incident_id) AS x
     ON x.incident_id = i.incident_id;

-- (3) INNER JOIN: події без учасників випадають з результату
SELECT i.incident_id, i.place, x.cnt
FROM incident i
INNER JOIN (SELECT incident_id, COUNT(*) AS cnt
            FROM participant GROUP BY incident_id) AS x
     ON x.incident_id = i.incident_id;

-- План виконання запиту (execution plan)
EXPLAIN SELECT * FROM legal_document WHERE drawn_dt BETWEEN '2026-09-20' AND '2026-09-21';

-- Індекс прискорює пошук за діапазоном; MySQL створює індекс для PRIMARY KEY,
-- UNIQUE і FOREIGN KEY автоматично, додаткові — командою CREATE INDEX
CREATE INDEX idx_document_drawn ON legal_document (drawn_dt);
SHOW INDEX FROM legal_document;
EXPLAIN SELECT * FROM legal_document WHERE drawn_dt BETWEEN '2026-09-20' AND '2026-09-21';

-- ALTER TABLE: ADD / CHANGE (перейменування і зміна типу) / DROP / RENAME TO
-- (виконуємо на копії, щоб не зачепити робочі таблиці)
CREATE TABLE officer_copy AS SELECT officer_id, full_name, phone FROM patrol_officer;
ALTER TABLE officer_copy ADD COLUMN note VARCHAR(50) NULL AFTER full_name;
ALTER TABLE officer_copy CHANGE phone phone_number VARCHAR(20) NULL;
ALTER TABLE officer_copy DROP COLUMN note;
ALTER TABLE officer_copy RENAME TO officer_copy2;
DESCRIBE officer_copy2;
DROP TABLE officer_copy2;
