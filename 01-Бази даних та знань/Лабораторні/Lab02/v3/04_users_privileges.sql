-- =====================================================================
-- Лабораторна №2, варіант 7 (v3). Скрипт 4: облікові записи й привілеї
-- (розд. 1.6 методички: принцип мінімально необхідних прав).
-- Виконувати від імені root. Пароль root змінюють командою:
--   ALTER USER 'root'@'localhost' IDENTIFIED BY 'НОВИЙ_ПАРОЛЬ';
-- =====================================================================
SET NAMES utf8mb4;

DROP USER IF EXISTS 'patrol3_app'@'localhost';
DROP USER IF EXISTS 'patrol3_reader'@'localhost';

-- 1) Застосунок: змінює дані лише у БД patrol_police_v3
CREATE USER 'patrol3_app'@'localhost' IDENTIFIED BY 'Lab2_app_pwd!';
GRANT SELECT, INSERT, UPDATE, DELETE ON patrol_police_v3.* TO 'patrol3_app'@'localhost';

-- 2) Лише читання (наприклад, для контролюючих осіб)
CREATE USER 'patrol3_reader'@'localhost' IDENTIFIED BY 'Lab2_read_pwd!';
GRANT SELECT ON patrol_police_v3.* TO 'patrol3_reader'@'localhost';

SHOW GRANTS FOR 'patrol3_app'@'localhost';
SHOW GRANTS FOR 'patrol3_reader'@'localhost';

-- Забираємо зайве право: застосунок не має видаляти дані
REVOKE DELETE ON patrol_police_v3.* FROM 'patrol3_app'@'localhost';
SHOW GRANTS FOR 'patrol3_app'@'localhost';

SELECT user, host FROM mysql.user ORDER BY user;
