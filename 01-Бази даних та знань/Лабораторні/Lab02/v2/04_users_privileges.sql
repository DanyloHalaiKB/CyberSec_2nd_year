-- =====================================================================
-- Лабораторна №2, варіант 7 (v2). Скрипт 4: облікові записи й привілеї
-- (розд. 1.6 методички: принцип мінімально необхідних прав).
-- Виконувати від імені root. Користувачі мають інші імена, ніж у v1.
-- Пароль root змінюється командою (значення пароля підставте своє):
--   ALTER USER 'root'@'localhost' IDENTIFIED BY 'НОВИЙ_ПАРОЛЬ';
-- =====================================================================
SET NAMES utf8mb4;

DROP USER IF EXISTS 'patrol2_app'@'localhost';
DROP USER IF EXISTS 'patrol2_reader'@'localhost';

-- 1) Обліковий запис застосунку: змінює дані лише у БД patrol_police_v2
CREATE USER 'patrol2_app'@'localhost' IDENTIFIED BY 'Lab2_app_pwd!';
GRANT SELECT, INSERT, UPDATE, DELETE ON patrol_police_v2.* TO 'patrol2_app'@'localhost';

-- 2) Обліковий запис лише для читання (наприклад, для контролюючих осіб)
CREATE USER 'patrol2_reader'@'localhost' IDENTIFIED BY 'Lab2_read_pwd!';
GRANT SELECT ON patrol_police_v2.* TO 'patrol2_reader'@'localhost';

SHOW GRANTS FOR 'patrol2_app'@'localhost';
SHOW GRANTS FOR 'patrol2_reader'@'localhost';

-- Забираємо зайве право (REVOKE): застосунок не має видаляти дані
REVOKE DELETE ON patrol_police_v2.* FROM 'patrol2_app'@'localhost';
SHOW GRANTS FOR 'patrol2_app'@'localhost';

SELECT user, host FROM mysql.user ORDER BY user;
