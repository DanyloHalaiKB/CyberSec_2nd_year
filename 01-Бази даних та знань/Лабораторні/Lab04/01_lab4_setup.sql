-- Лабораторна №4. Підготовка БД і користувача для веб-застосунку.
-- Виконувати під root у консолі mysql:  SOURCE 01_lab4_setup.sql
SET NAMES utf8mb4;
USE patrol_police_lab3;

ALTER TABLE patrol_officer
    ADD COLUMN photo_file VARCHAR(100) NULL DEFAULT NULL AFTER phone;

-- окремий користувач застосунку з мінімальними правами
DROP USER IF EXISTS 'lab4_app'@'localhost';
CREATE USER 'lab4_app'@'localhost' IDENTIFIED BY 'qwerty';

-- повний набір операцій лише для трьох таблиць лабораторної
GRANT SELECT, INSERT, UPDATE, DELETE ON patrol_police_lab3.patrol_officer TO 'lab4_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON patrol_police_lab3.person         TO 'lab4_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON patrol_police_lab3.legal_document TO 'lab4_app'@'localhost';
-- лише читання: подання з лаб. 3 і довідники для випадних списків / перевірки посилань
GRANT SELECT ON patrol_police_lab3.v_document_public TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.unit              TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.article           TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.participant       TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.incident          TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.shift_crew        TO 'lab4_app'@'localhost';
GRANT SELECT ON patrol_police_lab3.imposed_penalty   TO 'lab4_app'@'localhost';

SHOW GRANTS FOR 'lab4_app'@'localhost';
