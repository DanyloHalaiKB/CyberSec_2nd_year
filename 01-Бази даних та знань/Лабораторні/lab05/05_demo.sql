-- =====================================================================
-- Лабораторна №5, варіант 7. Скрипт 5: демонстрація всіх завдань підряд.
-- Запускати під root ПІСЛЯ 00_run_all.sql на свіжій базі:
--   у mysql>:  SOURCE 05_demo.sql   (у PowerShell перенаправлення «<» не працює)
-- Скрипт лише показує роботу; для звіту ті самі команди виконують вручну.
-- Останній оператор (хибний період) навмисно завершується ERROR 1644:
-- він винесений в кінець, щоб SOURCE встиг виконати все попереднє.
-- Невдалі виклики транзакційних процедур помилок не дають: текст
-- повертається в OUT-параметрі.
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_lab3;

SELECT '=== Завдання 1. Звіт за період (процедура pr_report_fines) ===' AS step;
CALL pr_report_fines('2026-09-20', '2026-09-30', @n);
SELECT @n AS docs_in_period;
CALL pr_report_fines('2026-09-23', '2026-09-25', @n);
SELECT @n AS docs_in_period;

SELECT '=== Завдання 2. Функції ===' AS step;
SELECT routine_name, is_deterministic, sql_data_access
FROM information_schema.ROUTINES
WHERE routine_schema = 'patrol_police_lab3' AND routine_type = 'FUNCTION'
ORDER BY routine_name;

SELECT 'а) окремий виклик через SELECT' AS step;
SELECT fn_fines_officer(7) AS fines_officer_7,
       fn_fines_officer(2) AS fines_officer_2,
       fn_fines_officer(4) AS fines_officer_4_no_docs,
       fn_fines_person(1)  AS fines_person_1,
       fn_percent(850, 18940) AS percent_example;

SELECT 'б) у запиті для невеликої вибірки (8 патрульних)' AS step;
SELECT officer_id, full_name, fn_fines_officer(officer_id) AS fines
FROM patrol_officer ORDER BY fines DESC, officer_id;

SELECT 'б) той самий результат одним JOIN + GROUP BY (підхід для великих таблиць)' AS step;
SELECT o.officer_id, o.full_name, COALESCE(x.fines, 0) AS fines
FROM patrol_officer o
LEFT JOIN (SELECT d.officer_id, SUM(ip.penalty_size) AS fines
           FROM legal_document d
           JOIN imposed_penalty ip ON ip.doc_id = d.doc_id
           JOIN penalty_type pt    ON pt.penalty_type_id = ip.penalty_type_id
           WHERE d.is_actual > 0 AND pt.penalty_name = 'Штраф'
           GROUP BY d.officer_id) x ON x.officer_id = o.officer_id
ORDER BY fines DESC, o.officer_id;

SELECT 'в) в операторі UPDATE (заповнення поля total_fines)' AS step;
SELECT officer_id, full_name, total_fines FROM patrol_officer ORDER BY officer_id;
UPDATE patrol_officer SET total_fines = fn_fines_officer(officer_id);
SELECT officer_id, full_name, total_fines FROM patrol_officer ORDER BY officer_id;

SELECT 'в) оптимізований UPDATE: JOIN з агрегованою вибіркою (для великих даних)' AS step;
UPDATE patrol_officer SET total_fines = 0;
UPDATE patrol_officer o
LEFT JOIN (SELECT d.officer_id, SUM(ip.penalty_size) AS fines
           FROM legal_document d
           JOIN imposed_penalty ip ON ip.doc_id = d.doc_id
           JOIN penalty_type pt    ON pt.penalty_type_id = ip.penalty_type_id
           WHERE d.is_actual > 0 AND pt.penalty_name = 'Штраф'
           GROUP BY d.officer_id) x ON x.officer_id = o.officer_id
SET o.total_fines = COALESCE(x.fines, 0);
SELECT officer_id, full_name, total_fines FROM patrol_officer ORDER BY officer_id;

SELECT '=== Завдання 3. Автоматизація: pr_register_penalty (функція викликається з процедури) ===' AS step;
SELECT 'Стан до:' AS step;
SELECT doc_id, penalty_type_id, penalty_size, imposed_by, execution_status FROM imposed_penalty WHERE doc_id = 4;
SELECT officer_id, total_fines FROM patrol_officer WHERE officer_id = 7;
SELECT COUNT(*) AS journal_rows FROM operation_journal;
SELECT COUNT(*) AS error_rows   FROM error_log;

SELECT 'Успішний виклик: штраф 425.00 за документом 4 (поліція)' AS step;
CALL pr_register_penalty(4, 3, 425.00, 'поліція', @r);
SELECT @r AS result;
SELECT doc_id, penalty_type_id, penalty_size, imposed_by, execution_status FROM imposed_penalty WHERE doc_id = 4;
SELECT officer_id, total_fines FROM patrol_officer WHERE officer_id = 7;
SELECT * FROM operation_journal;

SELECT 'Невдалі виклики (кожен завершується відкатом)' AS step;
CALL pr_register_penalty(1, 3, 100.00, 'поліція', @r);   SELECT @r AS result_inactive_doc;
CALL pr_register_penalty(999, 3, 100.00, 'поліція', @r); SELECT @r AS result_no_doc;
CALL pr_register_penalty(11, 3, 100.00, 'поліція', @r);  SELECT @r AS result_court_article;
CALL pr_register_penalty(4, 3, -5.00, 'поліція', @r);    SELECT @r AS result_negative_size;
CALL pr_register_penalty(4, 3, 50.00, 'поліція', @r);    SELECT @r AS result_duplicate;
SELECT 'Стан після невдалих викликів (змін немає):' AS step;
SELECT doc_id, penalty_type_id, penalty_size FROM imposed_penalty WHERE doc_id IN (1, 4, 11) ORDER BY doc_id;
SELECT officer_id, total_fines FROM patrol_officer WHERE officer_id = 7;
SELECT COUNT(*) AS journal_rows FROM operation_journal;
SELECT log_id, op_code, sqlstate_code, message FROM error_log;

SELECT '=== Завдання 4а. Привілейовані документи, монопольний режим (SERIALIZABLE) ===' AS step;
SELECT 'Вихідний стан: три привілейовані документи патрульного 7' AS step;
SELECT doc_id, form_number, fines_sum FROM v_document_privileged WHERE officer_id = 7 ORDER BY doc_id;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE officer_id = 7 ORDER BY doc_id;

SELECT 'Успішний виклик: документ 4 стає привілейованим, квота 3 заповнена -> статус знімається з документа з найменшою сумою штрафів' AS step;
CALL pr_set_privileged_excl(4, NULL, @r);
SELECT @r AS result;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE officer_id = 7 ORDER BY doc_id;

SELECT 'Виклик із відкатом: документ 1 неактуальний' AS step;
CALL pr_set_privileged_excl(1, NULL, @r);
SELECT @r AS result;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE officer_id = 7 ORDER BY doc_id;

SELECT 'Виклик із відкатом: вказано для зняття документ, який не є привілейованим (id 10)' AS step;
CALL pr_set_privileged_excl(3, 10, @r);
SELECT @r AS result;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE officer_id = 7 ORDER BY doc_id;
SELECT log_id, op_code, message FROM error_log ORDER BY log_id;

SELECT '=== Завдання 4б. Багатокористувацький режим (REPEATABLE READ + FOR UPDATE) ===' AS step;
SELECT @@transaction_isolation AS isolation_level;
SELECT 'Успішний виклик: документ 3 повертає привілей, квота заповнена -> статус знімається з найслабшого' AS step;
CALL pr_set_privileged(3, NULL, @r);
SELECT @r AS result;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE officer_id = 7 ORDER BY doc_id;

SELECT 'Виклик із відкатом: документ 5 уже привілейований' AS step;
CALL pr_set_privileged(5, NULL, @r);
SELECT @r AS result;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE officer_id = 7 ORDER BY doc_id;

SELECT 'Явно вказано, у кого забрати статус: документ 4 привілейований, забираємо в документа 12' AS step;
CALL pr_set_privileged(4, 12, @r);
SELECT @r AS result;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE officer_id = 7 ORDER BY doc_id;

SELECT 'Додатково: оптимістичне блокування (документ 12 повертає привілей)' AS step;
CALL pr_set_privileged_opt(12, NULL, @r);
SELECT @r AS result;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE officer_id = 7 ORDER BY doc_id;

SELECT '=== Завдання 5. Журнал збоїв: кожен відкат записано ===' AS step;
SELECT log_id, op_code, sqlstate_code, LEFT(message, 70) AS message, db_user, created_at FROM error_log ORDER BY log_id;
SELECT journal_id, op_code, LEFT(description, 70) AS description FROM operation_journal ORDER BY journal_id;

SELECT '=== Додатково: подання v_document_actual / v_document_public бачать значення 2 ===' AS step;
SELECT (SELECT COUNT(*) FROM legal_document) AS in_table,
       (SELECT COUNT(*) FROM v_document_actual) AS in_view_actual,
       (SELECT COUNT(*) FROM v_document_public) AS in_view_public,
       (SELECT COUNT(*) FROM legal_document WHERE is_actual = 2) AS privileged;

SELECT '=== Навмисна помилка: хибний період (очікується ERROR 1644) ===' AS step;
CALL pr_report_fines('2026-10-01', '2026-09-01', @n);
