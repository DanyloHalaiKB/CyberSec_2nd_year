-- =====================================================================
-- Лабораторна №5, варіант 7 (Облвідділ ДАІ / Управління патрульної поліції).
-- Скрипт 1: підготовка БД patrol_police_lab3 до серверних процедур,
-- функцій і транзакцій.
--
-- Запускати під root ПІСЛЯ Lab 3 (00_run_all.sql) і Lab 4 (01_lab4_setup.sql):
--   SOURCE 01_lab5_setup.sql
--
-- Що робить:
--  1) створює обліковий запис lab5_author: від його імені виконуються
--     процедури й функції (права лише на одну БД, входити під ним не можна);
--  2) розширює поле is_actual: 0 неактуальний, 1 актуальний, 2 привілейований;
--  3) оновлює подання і тригер Lab 3 так, щоб вони знали про значення 2;
--  4) додає поле patrol_officer.total_fines (заповнюється функцією);
--  5) створює журнал успішних операцій і журнал помилок (відкатів);
--  6) створює подання v_document_privileged;
--  7) робить три документи патрульного №7 привілейованими (вихідні дані
--     для завдання 4).
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_lab3;

-- ---------- 1. Автор процедур (не root, права лише на потрібну БД) ----------
DROP USER IF EXISTS 'lab5_author'@'localhost';
CREATE USER 'lab5_author'@'localhost' IDENTIFIED BY 'Lab5_author_locked_2026' ACCOUNT LOCK;
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON patrol_police_lab3.* TO 'lab5_author'@'localhost';

-- ---------- 2. Поле is_actual: додаємо значення 2 ----------
ALTER TABLE legal_document
    MODIFY COLUMN is_actual TINYINT NOT NULL DEFAULT 1
    COMMENT '0 неактуальний, 1 актуальний, 2 привілейований (пріоритетний розгляд)';

ALTER TABLE legal_document
    ADD CONSTRAINT chk_document_actual CHECK (is_actual IN (0, 1, 2));

-- ---------- 3. Подання і тригер Lab 3 враховують значення 2 ----------
-- Привілейований документ теж актуальний, тому подання мають його показувати.
CREATE OR REPLACE VIEW v_document_actual AS
SELECT * FROM legal_document WHERE is_actual IN (1, 2);

CREATE OR REPLACE VIEW v_document_public AS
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
WHERE d.is_actual IN (1, 2);

DROP TRIGGER IF EXISTS trg_document_no_delete_actual;
DELIMITER $$
CREATE TRIGGER trg_document_no_delete_actual
BEFORE DELETE ON legal_document FOR EACH ROW
BEGIN
    IF OLD.is_actual > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Заборонено вилучати актуальний документ: спочатку встановіть is_actual = 0';
    END IF;
END$$
DELIMITER ;

-- ---------- 4. Поле «сума штрафів» у патрульного ----------
ALTER TABLE patrol_officer
    ADD COLUMN total_fines DECIMAL(12,2) NOT NULL DEFAULT 0
    COMMENT 'Сума штрафів за актуальними документами (рахує функція fn_fines_officer)'
    AFTER unit_id;

-- ---------- 5. Журнали ----------
DROP TABLE IF EXISTS operation_journal;
CREATE TABLE operation_journal (
    journal_id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
    op_code      VARCHAR(40)  NOT NULL COMMENT 'код операції',
    description  VARCHAR(255) NULL     COMMENT 'що саме зроблено',
    db_user      VARCHAR(100) NOT NULL COMMENT 'USER(): хто викликав',
    created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (journal_id)
) ENGINE=InnoDB COMMENT='Журнал успішних операцій (аудит)';

DROP TABLE IF EXISTS error_log;
CREATE TABLE error_log (
    log_id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    op_code        VARCHAR(40)  NOT NULL COMMENT 'код операції, у якій був відкат',
    sqlstate_code  CHAR(5)      NULL     COMMENT 'SQLSTATE помилки',
    message        TEXT         NULL     COMMENT 'текст помилки',
    db_user        VARCHAR(100) NOT NULL COMMENT 'USER(): хто викликав',
    created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (log_id)
) ENGINE=InnoDB COMMENT='Журнал збоїв: кожен відкат транзакції';

-- ---------- 6. Подання привілейованих документів ----------
CREATE OR REPLACE VIEW v_document_privileged AS
SELECT d.doc_id                                   AS doc_id,
       d.form_number                              AS form_number,
       o.officer_id                               AS officer_id,
       o.full_name                                AS officer,
       p.full_name                                AS person,
       d.drawn_dt                                 AS drawn_dt,
       COALESCE(SUM(CASE WHEN pt.penalty_name = 'Штраф' THEN ip.penalty_size END), 0) AS fines_sum
FROM legal_document d
JOIN patrol_officer o  ON o.officer_id      = d.officer_id
JOIN participant pa    ON pa.participant_id = d.participant_id
JOIN person p          ON p.person_id       = pa.person_id
LEFT JOIN imposed_penalty ip ON ip.doc_id = d.doc_id
LEFT JOIN penalty_type pt    ON pt.penalty_type_id = ip.penalty_type_id
WHERE d.is_actual = 2
GROUP BY d.doc_id, d.form_number, o.officer_id, o.full_name, p.full_name, d.drawn_dt;

-- ---------- 7. Вихідні дані завдання 4: три привілейовані документи ----------
-- Патрульний №7 (Гнатів) має чотири актуальні документи: 3, 4, 5, 12.
-- Привілейованими робимо 3 (штрафів немає), 5 (17000) і 12 (850).
UPDATE legal_document SET is_actual = 2 WHERE doc_id IN (3, 5, 12);

SELECT doc_id, form_number, officer_id, review_status, is_actual
FROM legal_document
WHERE officer_id = 7
ORDER BY doc_id;
