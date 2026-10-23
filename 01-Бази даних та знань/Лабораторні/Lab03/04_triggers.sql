-- =====================================================================
-- Лабораторна №3, варіант 7. Скрипт 4: тригери (завдання 10).
-- Запускати після 03_lab3_tasks.sql (потрібне поле is_actual).
--
-- Тригер 1 (завдання 10 за п. 5 методички): забороняє вилучення АКТУАЛЬНОГО
--   документа з таблиці legal_document; вилучити можна лише неактуальний.
-- Тригер 2 (власна задача, обмеження з Lab1): подія має відбуватися в межах
--   часу наряду, який на неї виїхав (перевірка між двома таблицями).
-- Тригер 3 (приклад із методички, адаптований): статус розгляду документа
--   не можна перевести «через етап» (більше ніж на 1 крок за один UPDATE);
--   у такому разі зміна мовчки скасовується.
-- DELIMITER потрібен, бо тіло тригера містить крапки з комою.
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_lab3;

DROP TRIGGER IF EXISTS trg_document_no_delete_actual;
DROP TRIGGER IF EXISTS trg_incident_in_shift;
DROP TRIGGER IF EXISTS trg_document_status_step;

DELIMITER $$

CREATE TRIGGER trg_document_no_delete_actual
BEFORE DELETE ON legal_document FOR EACH ROW
BEGIN
    IF OLD.is_actual = 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Заборонено вилучати актуальний документ: спочатку встановіть is_actual = 0';
    END IF;
END$$

CREATE TRIGGER trg_incident_in_shift
BEFORE INSERT ON incident FOR EACH ROW
BEGIN
    DECLARE v_start DATETIME;
    DECLARE v_end   DATETIME;
    SELECT start_dt, end_dt INTO v_start, v_end
    FROM shift WHERE shift_id = NEW.shift_id;
    IF NEW.event_dt < v_start OR NEW.event_dt > v_end THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Подія поза часом наряду: перевірте event_dt і shift_id';
    END IF;
END$$

CREATE TRIGGER trg_document_status_step
BEFORE UPDATE ON legal_document FOR EACH ROW
BEGIN
    -- ENUM('складено','на розгляді','розглянуто','оскаржено'): +0 дає номер значення
    IF (NEW.review_status + 0) - (OLD.review_status + 0) > 1 THEN
        SET NEW.review_status = OLD.review_status;
    END IF;
END$$

DELIMITER ;

-- Перелік тригерів поточної БД
SELECT trigger_name, action_timing, event_manipulation, event_object_table
FROM information_schema.TRIGGERS
WHERE trigger_schema = DATABASE()
ORDER BY trigger_name;
