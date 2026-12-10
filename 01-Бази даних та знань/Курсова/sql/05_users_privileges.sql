-- =====================================================================
-- Курсова робота, варіант 7 «Інформаційно-довідникова підсистема аеропорту»
-- Скрипт 5. Облікові записи MySQL для веб-застосунку (принцип мінімальних привілеїв)
--
-- Застосунок НЕ підключається до БД як root. Є два технічні облікові записи:
--   airport_guest - лише читання публічних даних (табло, довідники)
--                   для сторінок, доступних без входу;
--   airport_app   - робочий обліковий запис для персоналу (диспетчер, адмін):
--                   читання/зміна даних, але БЕЗ права змінювати структуру БД
--                   (DROP, ALTER, CREATE) і БЕЗ права видаляти чи правити журнал аудиту.
-- Паролі нижче тестові; перед захистом їх варто змінити і в config.php.
-- =====================================================================

SET NAMES utf8mb4;
USE airport_db;

DROP USER IF EXISTS 'airport_guest'@'localhost';
DROP USER IF EXISTS 'airport_app'@'localhost';

CREATE USER 'airport_guest'@'localhost' IDENTIFIED BY 'Guest#Airport2026';
CREATE USER 'airport_app'@'localhost'   IDENTIFIED BY 'App#Airport2026';

-- ---- airport_guest: тільки SELECT на публічні об'єкти ----
-- Представлення v_board за замовчуванням має SQL SECURITY DEFINER, тому
-- гостю не потрібні права на базові таблиці (flight_instance, flight тощо).
GRANT SELECT ON airport_db.v_board  TO 'airport_guest'@'localhost';
GRANT SELECT ON airport_db.airline  TO 'airport_guest'@'localhost';
GRANT SELECT ON airport_db.airport  TO 'airport_guest'@'localhost';
GRANT SELECT ON airport_db.terminal TO 'airport_guest'@'localhost';

-- ---- airport_app: робота з даними ----
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.airline         TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.aircraft_model  TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.aircraft        TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.airport         TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.terminal        TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.gate            TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.flight          TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.flight_day      TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.flight_instance TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.passenger       TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON airport_db.ticket          TO 'airport_app'@'localhost';
GRANT SELECT, INSERT, UPDATE         ON airport_db.app_user        TO 'airport_app'@'localhost';
-- журнал аудиту: лише додавати й читати (сліди не можна стерти через застосунок)
GRANT SELECT, INSERT                 ON airport_db.audit_log       TO 'airport_app'@'localhost';
-- представлення
GRANT SELECT ON airport_db.v_instance_window  TO 'airport_app'@'localhost';
GRANT SELECT ON airport_db.v_board            TO 'airport_app'@'localhost';
GRANT SELECT ON airport_db.v_punctuality      TO 'airport_app'@'localhost';
GRANT SELECT ON airport_db.v_load             TO 'airport_app'@'localhost';
GRANT SELECT ON airport_db.v_gate_conflicts   TO 'airport_app'@'localhost';
GRANT SELECT ON airport_db.v_passenger_masked TO 'airport_app'@'localhost';
-- процедури
GRANT EXECUTE ON PROCEDURE airport_db.sp_generate_day        TO 'airport_app'@'localhost';
GRANT EXECUTE ON PROCEDURE airport_db.sp_generate_period     TO 'airport_app'@'localhost';
GRANT EXECUTE ON PROCEDURE airport_db.sp_airline_punctuality TO 'airport_app'@'localhost';

SHOW GRANTS FOR 'airport_guest'@'localhost';
SHOW GRANTS FOR 'airport_app'@'localhost';

-- Перевірка (виконати вручну, увійшовши як airport_guest):
--   mysql -u airport_guest -p airport_db
--   SELECT COUNT(*) FROM v_board;          -- працює
--   SELECT * FROM passenger;               -- ERROR 1142: SELECT command denied
--   DELETE FROM airline;                   -- ERROR 1142: DELETE command denied
