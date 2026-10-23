-- =====================================================================
-- Лабораторна №2, варіант 7 (v3). Скрипт 3: вибірка даних (п. 2.4),
-- приклади з розд. 1.5 методички та перевірка обмежень (а)-(д) з Lab1 v2.
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_v3;

-- ---- 2.4. Вибірка з кожної з 18 таблиць ----------------------------
SELECT * FROM unit;
SELECT * FROM patrol_officer;
SELECT * FROM vehicle_model;
SELECT * FROM police_car;
SELECT * FROM shift;
SELECT * FROM shift_crew;
SELECT * FROM event_type;
SELECT * FROM incident_call;
SELECT * FROM response_basis;
SELECT * FROM incident;
SELECT * FROM person;
SELECT * FROM vehicle;
SELECT * FROM participant;
SELECT * FROM article;
SELECT * FROM penalty_type;
SELECT * FROM sanction;
SELECT * FROM legal_document;
SELECT * FROM imposed_penalty;

-- ---- Службові команди (розд. 1.2, 1.4) ------------------------------
SELECT VERSION(), CURRENT_DATE;
SELECT DATABASE();
SHOW TABLES;

-- ---- 1.5.1-1.5.2. Максимум і рядок із максимумом --------------------
-- Найбільший призначений штраф
SELECT MAX(ip.penalty_size) AS max_fine
FROM imposed_penalty ip
JOIN penalty_type pt ON pt.penalty_type_id = ip.penalty_type_id
WHERE pt.penalty_name = 'Штраф';

-- Документ із найбільшим штрафом (вкладений запит)
SELECT d.form_number, d.doc_kind, ip.penalty_size
FROM imposed_penalty ip
JOIN legal_document d ON d.doc_id = ip.doc_id
WHERE ip.penalty_type_id = 3
  AND ip.penalty_size = (SELECT MAX(penalty_size) FROM imposed_penalty WHERE penalty_type_id = 3);

-- ---- 1.5.3. З'єднання за зовнішніми ключами --------------------------
-- Документи: хто, за якою статтею, хто склав, у якій події
SELECT d.form_number, d.doc_kind, p.full_name AS person,
       CONCAT(a.code, ' ст. ', a.article_number,
              IF(a.part = '—', '', CONCAT(' ч. ', a.part))) AS article,
       a.jurisdiction, po.full_name AS officer, i.incident_id, d.review_status
FROM legal_document d
JOIN participant pa    ON pa.participant_id = d.participant_id
JOIN person p          ON p.person_id       = pa.person_id
JOIN incident i        ON i.incident_id     = pa.incident_id
JOIN article a         ON a.article_id      = d.article_id
JOIN patrol_officer po ON po.officer_id     = d.officer_id
ORDER BY d.doc_id;

-- Учасники кожної події з роллю і ТЗ (LEFT JOIN: у пішохода/свідка ТЗ немає)
SELECT i.incident_id, et.type_name, p.full_name, pa.participant_role,
       v.plate_number, CONCAT(m.brand, ' ', m.model_name) AS model
FROM participant pa
JOIN incident i        ON i.incident_id = pa.incident_id
JOIN event_type et     ON et.type_id    = i.actual_type_id
JOIN person p          ON p.person_id   = pa.person_id
LEFT JOIN vehicle v    ON v.vehicle_id  = pa.vehicle_id
LEFT JOIN vehicle_model m ON m.model_id = v.model_id
ORDER BY i.incident_id, pa.participant_id;

-- Рішення за документом: основне й додаткове стягнення (документ ААД-000103)
SELECT d.form_number, pt.penalty_name, ip.penalty_size, pt.size_unit,
       s.sanction_kind, ip.imposed_by, ip.execution_status
FROM imposed_penalty ip
JOIN legal_document d ON d.doc_id = ip.doc_id
JOIN penalty_type pt  ON pt.penalty_type_id = ip.penalty_type_id
LEFT JOIN sanction s  ON s.article_id = d.article_id AND s.penalty_type_id = ip.penalty_type_id
WHERE d.form_number = 'ААД-000103';

-- Заявлений і фактичний тип події (рольові посилання на R7)
SELECT c.call_id, dt.type_name AS declared_type, at.type_name AS actual_type
FROM incident i
JOIN incident_call c ON c.call_id   = i.call_id
JOIN event_type dt   ON dt.type_id  = c.declared_type_id
JOIN event_type at   ON at.type_id  = i.actual_type_id
WHERE c.declared_type_id <> i.actual_type_id;

-- Підрозділи та командири (LEFT JOIN залишає підрозділ без командира)
SELECT u.unit_name, o.full_name AS commander
FROM unit u
LEFT JOIN patrol_officer o ON o.officer_id = u.commander_id
ORDER BY u.unit_id;

-- ---- NULL і зовнішнє з'єднання --------------------------------------
-- Виклики, на які ще не було події (LEFT JOIN ... IS NULL)
SELECT c.call_id, c.received_dt, c.address
FROM incident_call c
LEFT JOIN incident i ON i.call_id = c.call_id
WHERE i.incident_id IS NULL;

-- Події з ініціативи поліції (виклику немає)
SELECT i.incident_id, b.basis_name, i.place
FROM incident i
JOIN response_basis b ON b.basis_id = i.basis_id
WHERE i.call_id IS NULL;

-- ---- Агрегація: GROUP BY, HAVING -----------------------------------
-- Кількість подій за підставою реагування
SELECT b.basis_name, b.police_initiative, COUNT(i.incident_id) AS incidents
FROM response_basis b
LEFT JOIN incident i ON i.basis_id = b.basis_id
GROUP BY b.basis_id, b.basis_name, b.police_initiative
ORDER BY incidents DESC;

-- Час реагування на виклик (хвилини від надходження до події)
SELECT c.call_id, TIMESTAMPDIFF(MINUTE, c.received_dt, i.event_dt) AS response_min
FROM incident i
JOIN incident_call c ON c.call_id = i.call_id
ORDER BY c.call_id;

-- Особи, що були учасниками більш ніж однієї події (HAVING — умова на групу)
SELECT p.full_name, COUNT(*) AS incidents
FROM participant pa
JOIN person p ON p.person_id = pa.person_id
GROUP BY p.person_id, p.full_name
HAVING COUNT(*) > 1;

-- ---- Перевірка обмежень з Lab1 v2: кожен запит має дати Empty set ----
-- (а) підстава "виклик" <=> заповнено call_id; ініціатива поліції => call_id порожній
SELECT i.incident_id, b.basis_name, i.call_id
FROM incident i
JOIN response_basis b ON b.basis_id = i.basis_id
WHERE (b.basis_name = 'Виклик на лінію 102' AND i.call_id IS NULL)
   OR (b.police_initiative = TRUE AND i.call_id IS NOT NULL);

-- (б) патрульний, що склав документ, входив до наряду, який працював на події
SELECT d.doc_id, d.officer_id, i.shift_id
FROM legal_document d
JOIN participant pa ON pa.participant_id = d.participant_id
JOIN incident i     ON i.incident_id     = pa.incident_id
LEFT JOIN shift_crew sc ON sc.shift_id = i.shift_id AND sc.officer_id = d.officer_id
WHERE sc.crew_id IS NULL;

-- (в) вид стягнення є в санкції статті, розмір у межах (виняток — усне зауваження);
--     для видів "без розміру" розмір порожній
SELECT ip.imposed_id, d.article_id, pt.penalty_name, ip.penalty_size
FROM imposed_penalty ip
JOIN legal_document d ON d.doc_id = ip.doc_id
JOIN penalty_type pt  ON pt.penalty_type_id = ip.penalty_type_id
LEFT JOIN sanction s  ON s.article_id = d.article_id AND s.penalty_type_id = ip.penalty_type_id
WHERE pt.penalty_name <> 'Усне зауваження'
  AND ( s.sanction_id IS NULL
        OR (pt.size_unit =  'без розміру' AND ip.penalty_size IS NOT NULL)
        OR (pt.size_unit <> 'без розміру' AND (ip.penalty_size IS NULL
            OR ip.penalty_size NOT BETWEEN s.min_size AND s.max_size)) );

-- (г) постанову на місці виносять лише за статтею з підвідомчістю "поліція"
SELECT d.doc_id, d.form_number, a.jurisdiction
FROM legal_document d
JOIN article a ON a.article_id = d.article_id
WHERE d.doc_kind = 'постанова' AND a.jurisdiction <> 'поліція';

-- (д) у кожному наряді рівно один старший
SELECT s.shift_id, SUM(sc.crew_role = 'старший') AS seniors
FROM shift s
LEFT JOIN shift_crew sc ON sc.shift_id = s.shift_id
GROUP BY s.shift_id
HAVING COALESCE(SUM(sc.crew_role = 'старший'), 0) <> 1;

-- Додатково: подія відбулася в межах часу наряду
SELECT i.incident_id, i.event_dt, s.start_dt, s.end_dt
FROM incident i
JOIN shift s ON s.shift_id = i.shift_id
WHERE i.event_dt NOT BETWEEN s.start_dt AND s.end_dt;
