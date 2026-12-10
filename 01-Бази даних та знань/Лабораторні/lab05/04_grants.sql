-- =====================================================================
-- Лабораторна №5, варіант 7. Скрипт 4: права доступу.
-- Запускати під root після 03_procedures.sql.
--
-- 1) lab4_app (користувач сайту з Лаб. 4) отримує право лише викликати
--    нові процедури й функції, а нові журнали може тільки читати.
--    Процедури виконуються з правами автора (SQL SECURITY DEFINER),
--    тому додаткових прав на таблиці для цього не потрібно.
-- 2) lab5_operator (додатково): може ТІЛЬКИ викликати процедури
--    і не має прав на жодну таблицю.
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_lab3;

-- ---------- сайт (lab4_app) ----------
GRANT EXECUTE ON FUNCTION  patrol_police_lab3.fn_fines_officer      TO 'lab4_app'@'localhost';
GRANT EXECUTE ON FUNCTION  patrol_police_lab3.fn_fines_person       TO 'lab4_app'@'localhost';
GRANT EXECUTE ON FUNCTION  patrol_police_lab3.fn_privileged_count   TO 'lab4_app'@'localhost';
GRANT EXECUTE ON PROCEDURE patrol_police_lab3.pr_report_fines       TO 'lab4_app'@'localhost';
GRANT EXECUTE ON PROCEDURE patrol_police_lab3.pr_register_penalty   TO 'lab4_app'@'localhost';
GRANT EXECUTE ON PROCEDURE patrol_police_lab3.pr_set_privileged     TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.v_document_privileged TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.error_log             TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.operation_journal     TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.penalty_type          TO 'lab4_app'@'localhost';

-- ---------- оператор, якому дозволено лише процедури ----------
DROP USER IF EXISTS 'lab5_operator'@'localhost';
CREATE USER 'lab5_operator'@'localhost' IDENTIFIED BY 'qwerty5';
GRANT EXECUTE ON PROCEDURE patrol_police_lab3.pr_report_fines     TO 'lab5_operator'@'localhost';
GRANT EXECUTE ON PROCEDURE patrol_police_lab3.pr_register_penalty TO 'lab5_operator'@'localhost';
GRANT EXECUTE ON PROCEDURE patrol_police_lab3.pr_set_privileged   TO 'lab5_operator'@'localhost';

SHOW GRANTS FOR 'lab5_operator'@'localhost';
