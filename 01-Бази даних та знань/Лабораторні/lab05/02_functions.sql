-- =====================================================================
-- Лабораторна №5, варіант 7. Скрипт 2: користувацькі функції (завдання 2).
-- Таблиця 10, варіант 7: «сума штрафів інспектора або порушника».
-- Запускати під root після 01_lab5_setup.sql.
--
-- Правила: функція повертає одне значення, лише вхідні параметри,
-- у тілі обов'язковий RETURN, а характеристика вказана чесно:
--   READS SQL DATA  - функція читає таблиці;
--   DETERMINISTIC + NO SQL - лише обчислення з аргументів.
-- Без характеристики на MySQL 8 із бінарним журналом буде помилка 1418.
-- Автор функцій - lab5_author (права лише на цю БД), а не root.
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_lab3;

DROP FUNCTION IF EXISTS fn_fines_officer;
DROP FUNCTION IF EXISTS fn_fines_person;
DROP FUNCTION IF EXISTS fn_privileged_count;
DROP FUNCTION IF EXISTS fn_percent;

DELIMITER $$

-- Сума штрафів, накладених за актуальними документами патрульного (інспектора)
CREATE DEFINER = 'lab5_author'@'localhost'
FUNCTION fn_fines_officer(p_officer_id INT UNSIGNED)
RETURNS DECIMAL(12,2)
READS SQL DATA
SQL SECURITY DEFINER
COMMENT 'Сума штрафів за актуальними документами патрульного'
BEGIN
    DECLARE v_total DECIMAL(12,2);

    SELECT SUM(ip.penalty_size) INTO v_total
    FROM legal_document d
    JOIN imposed_penalty ip ON ip.doc_id = d.doc_id
    JOIN penalty_type pt    ON pt.penalty_type_id = ip.penalty_type_id
    WHERE d.officer_id = p_officer_id
      AND d.is_actual > 0
      AND pt.penalty_name = 'Штраф';

    RETURN IFNULL(v_total, 0);
END$$

-- Сума штрафів порушника (особи): документи, складені на її участь у подіях
CREATE DEFINER = 'lab5_author'@'localhost'
FUNCTION fn_fines_person(p_person_id INT UNSIGNED)
RETURNS DECIMAL(12,2)
READS SQL DATA
SQL SECURITY DEFINER
COMMENT 'Сума штрафів за актуальними документами особи'
BEGIN
    DECLARE v_total DECIMAL(12,2);

    SELECT SUM(ip.penalty_size) INTO v_total
    FROM participant pa
    JOIN legal_document d   ON d.participant_id = pa.participant_id
    JOIN imposed_penalty ip ON ip.doc_id = d.doc_id
    JOIN penalty_type pt    ON pt.penalty_type_id = ip.penalty_type_id
    WHERE pa.person_id = p_person_id
      AND d.is_actual > 0
      AND pt.penalty_name = 'Штраф';

    RETURN IFNULL(v_total, 0);
END$$

-- Кількість привілейованих документів патрульного (для перевірки квоти)
CREATE DEFINER = 'lab5_author'@'localhost'
FUNCTION fn_privileged_count(p_officer_id INT UNSIGNED)
RETURNS INT
READS SQL DATA
SQL SECURITY DEFINER
COMMENT 'Кількість привілейованих документів патрульного'
BEGIN
    DECLARE v_cnt INT;
    SELECT COUNT(*) INTO v_cnt
    FROM legal_document
    WHERE officer_id = p_officer_id AND is_actual = 2;
    RETURN v_cnt;
END$$

-- Частка від цілого у відсотках: лише обчислення, таблиць не читає
CREATE DEFINER = 'lab5_author'@'localhost'
FUNCTION fn_percent(p_part DECIMAL(12,2), p_total DECIMAL(12,2))
RETURNS DECIMAL(5,2)
DETERMINISTIC
NO SQL
SQL SECURITY DEFINER
COMMENT 'Частка p_part від p_total у відсотках'
BEGIN
    IF p_total IS NULL OR p_total = 0 OR p_part IS NULL THEN
        RETURN 0;
    END IF;
    RETURN ROUND(p_part * 100 / p_total, 2);
END$$

DELIMITER ;

-- Перелік функцій і їхніх характеристик
SELECT routine_name, is_deterministic, sql_data_access, security_type, definer
FROM information_schema.ROUTINES
WHERE routine_schema = DATABASE() AND routine_type = 'FUNCTION'
ORDER BY routine_name;
