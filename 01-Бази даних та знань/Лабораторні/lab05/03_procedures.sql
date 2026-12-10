-- =====================================================================
-- Лабораторна №5, варіант 7. Скрипт 3: серверні процедури.
-- Запускати під root після 02_functions.sql.
--
--  pr_report_fines            завдання 1: звіт за період (IN, IN, OUT + набір рядків)
--  pr_register_penalty        завдання 3: автоматизація з функцією, транзакція, журнали
--  pr_set_privileged_excl     завдання 4а: монопольний режим (SERIALIZABLE)
--  pr_set_privileged          завдання 4б: багатокористувацький режим, песимістичне
--                             блокування (SELECT ... FOR UPDATE)
--  pr_set_privileged_opt      завдання 4б (додатково): оптимістичне блокування
--
-- Завдання 5: у кожній транзакційній процедурі обробник EXIT HANDLER
-- спершу виконує ROLLBACK, а потім пише збій у error_log
-- (інакше запис скасувався б разом з транзакцією).
-- Автор процедур - lab5_author (права лише на цю БД), а не root.
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_lab3;

DROP PROCEDURE IF EXISTS pr_report_fines;
DROP PROCEDURE IF EXISTS pr_register_penalty;
DROP PROCEDURE IF EXISTS pr_set_privileged_excl;
DROP PROCEDURE IF EXISTS pr_set_privileged;
DROP PROCEDURE IF EXISTS pr_set_privileged_opt;

DELIMITER $$

-- ---------------------------------------------------------------------
-- Завдання 1. Звіт за період: по кожному патрульному кількість документів,
-- сума штрафів і частка в загальній сумі. Період задають параметри IN,
-- кількість документів за період повертається через OUT.
-- ---------------------------------------------------------------------
CREATE DEFINER = 'lab5_author'@'localhost'
PROCEDURE pr_report_fines(IN p_from DATE, IN p_to DATE, OUT p_docs INT)
READS SQL DATA
SQL SECURITY DEFINER
BEGIN
    DECLARE v_total DECIMAL(12,2) DEFAULT 0;

    IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Некоректний період: початок має бути не пізніше кінця';
    END IF;

    -- загальна сума штрафів за період (знаменник для частки)
    SELECT COALESCE(SUM(ip.penalty_size), 0) INTO v_total
    FROM legal_document d
    JOIN imposed_penalty ip ON ip.doc_id = d.doc_id
    JOIN penalty_type pt    ON pt.penalty_type_id = ip.penalty_type_id
    WHERE d.is_actual > 0
      AND pt.penalty_name = 'Штраф'
      AND d.drawn_dt >= p_from AND d.drawn_dt < p_to + INTERVAL 1 DAY;

    -- набір рядків для користувача; fn_percent - детермінована функція
    SELECT o.badge_number                                  AS badge,
           o.full_name                                     AS officer,
           COUNT(DISTINCT d.doc_id)                        AS docs,
           COALESCE(SUM(CASE WHEN pt.penalty_name = 'Штраф' THEN ip.penalty_size END), 0) AS fines_sum,
           fn_percent(COALESCE(SUM(CASE WHEN pt.penalty_name = 'Штраф' THEN ip.penalty_size END), 0),
                      v_total)                             AS share_pct
    FROM legal_document d
    JOIN patrol_officer o        ON o.officer_id = d.officer_id
    LEFT JOIN imposed_penalty ip ON ip.doc_id = d.doc_id
    LEFT JOIN penalty_type pt    ON pt.penalty_type_id = ip.penalty_type_id
    WHERE d.is_actual > 0
      AND d.drawn_dt >= p_from AND d.drawn_dt < p_to + INTERVAL 1 DAY
    GROUP BY o.officer_id, o.badge_number, o.full_name
    ORDER BY fines_sum DESC, docs DESC, o.full_name;

    SELECT COUNT(*) INTO p_docs
    FROM legal_document
    WHERE is_actual > 0
      AND drawn_dt >= p_from AND drawn_dt < p_to + INTERVAL 1 DAY;
END$$

-- ---------------------------------------------------------------------
-- Завдання 3. Призначення стягнення: транзакція + функція fn_fines_officer.
-- Правила (перевіряє сервер): документ існує і актуальний; вид стягнення
-- існує; видів «без розміру» (зауваження, попередження) розмір має бути
-- порожнім, для решти додатним; поліція не може призначати стягнення за
-- статтею, підсудною суду. Разом зі вставкою оновлюється сума штрафів
-- патрульного (функцією) і пишеться запис у журнал: усе або нічого.
-- ---------------------------------------------------------------------
CREATE DEFINER = 'lab5_author'@'localhost'
PROCEDURE pr_register_penalty(
    IN  p_doc_id  INT UNSIGNED,
    IN  p_type_id INT UNSIGNED,
    IN  p_size    DECIMAL(10,2),
    IN  p_by      VARCHAR(10),
    OUT p_result  VARCHAR(200)
)
MODIFIES SQL DATA
SQL SECURITY DEFINER
BEGIN
    DECLARE v_officer INT UNSIGNED DEFAULT NULL;
    DECLARE v_actual  TINYINT      DEFAULT NULL;
    DECLARE v_juris   VARCHAR(10)  DEFAULT NULL;
    DECLARE v_unit    VARCHAR(20)  DEFAULT NULL;
    DECLARE v_total   DECIMAL(12,2);
    DECLARE v_kod     CHAR(5)      DEFAULT NULL;
    DECLARE v_msg     TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_kod = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
        ROLLBACK;                                                   -- 1) спочатку відкат
        INSERT INTO error_log (op_code, sqlstate_code, message, db_user)
        VALUES ('REGISTER_PENALTY', v_kod, v_msg, USER());          -- 2) потім журнал
        COMMIT;                                                     -- запис журналу має лишитися
        SET p_result = LEFT(CONCAT('ПОМИЛКА: ', v_msg), 200);
    END;

    START TRANSACTION;

    -- блокуємо рядок документа; FOR UPDATE OF d не блокує рядок статті
    SELECT d.officer_id, d.is_actual, a.jurisdiction
      INTO v_officer, v_actual, v_juris
    FROM legal_document d
    JOIN article a ON a.article_id = d.article_id
    WHERE d.doc_id = p_doc_id
    FOR UPDATE OF d;

    IF v_officer IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Документ не знайдено';
    END IF;
    IF v_actual = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Документ неактуальний: стягнення призначати не можна';
    END IF;

    SELECT size_unit INTO v_unit FROM penalty_type WHERE penalty_type_id = p_type_id;
    IF v_unit IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Вид стягнення не знайдено';
    END IF;

    IF p_by IS NULL OR p_by NOT IN ('поліція', 'суд') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Стягнення призначає «поліція» або «суд»';
    END IF;
    IF v_juris = 'суд' AND p_by = 'поліція' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Стаття підсудна суду: поліція не може призначити стягнення';
    END IF;

    IF v_unit = 'без розміру' THEN
        IF p_size IS NOT NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Для цього виду стягнення розмір не вказують';
        END IF;
    ELSEIF p_size IS NULL OR p_size <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Розмір стягнення має бути додатним';
    END IF;

    INSERT INTO imposed_penalty (doc_id, penalty_type_id, penalty_size, imposed_by, decision_date, execution_status)
    VALUES (p_doc_id, p_type_id, p_size, p_by, CURDATE(), 'очікує виконання');

    -- виклик функції з процедури: перерахунок суми штрафів патрульного
    UPDATE patrol_officer
       SET total_fines = fn_fines_officer(v_officer)
     WHERE officer_id = v_officer;

    SELECT total_fines INTO v_total FROM patrol_officer WHERE officer_id = v_officer;

    INSERT INTO operation_journal (op_code, description, db_user)
    VALUES ('REGISTER_PENALTY',
            CONCAT('Документ ', p_doc_id, ': стягнення виду ', p_type_id,
                   ', розмір ', IFNULL(p_size, 'без розміру'), ', призначив ', p_by),
            USER());

    COMMIT;
    SET p_result = CONCAT('OK: стягнення додано, сума штрафів патрульного ', v_officer, ' = ', v_total);
END$$

-- ---------------------------------------------------------------------
-- Завдання 4а. Привілейований статус (is_actual = 2) з квотою 3 на
-- патрульного. Монопольний режим: найвищий рівень ізоляції SERIALIZABLE.
-- Якщо квота вже заповнена, статус знімається (is_actual -> 1) у документа
-- з найменшою сумою штрафів (при рівності з найстарішого за датою) або в
-- документа, чий id передано в p_demote_id. Дві зміни - в одній транзакції.
-- ---------------------------------------------------------------------
CREATE DEFINER = 'lab5_author'@'localhost'
PROCEDURE pr_set_privileged_excl(
    IN  p_doc_id    INT UNSIGNED,
    IN  p_demote_id INT UNSIGNED,
    OUT p_result    VARCHAR(200)
)
MODIFIES SQL DATA
SQL SECURITY DEFINER
BEGIN
    DECLARE c_quota     INT DEFAULT 3;
    DECLARE v_officer   INT UNSIGNED DEFAULT NULL;
    DECLARE v_actual    TINYINT      DEFAULT NULL;
    DECLARE v_cnt       INT          DEFAULT 0;
    DECLARE v_demote    INT UNSIGNED DEFAULT NULL;
    DECLARE v_fine_type INT UNSIGNED DEFAULT NULL;
    DECLARE v_kod       CHAR(5)      DEFAULT NULL;
    DECLARE v_msg       TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_kod = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO error_log (op_code, sqlstate_code, message, db_user)
        VALUES ('SET_PRIVILEGED_EXCL', v_kod, v_msg, USER());
        COMMIT;
        SET p_result = LEFT(CONCAT('ПОМИЛКА: ', v_msg), 200);
    END;

    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;   -- діє на наступну транзакцію
    START TRANSACTION;

    SELECT penalty_type_id INTO v_fine_type FROM penalty_type WHERE penalty_name = 'Штраф';

    SELECT officer_id, is_actual INTO v_officer, v_actual
    FROM legal_document WHERE doc_id = p_doc_id;

    IF v_officer IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Документ не знайдено';
    END IF;
    IF v_actual = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Неактуальний документ не може бути привілейованим';
    END IF;
    IF v_actual = 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Документ уже привілейований';
    END IF;

    SELECT COUNT(*) INTO v_cnt
    FROM legal_document WHERE officer_id = v_officer AND is_actual = 2;

    IF v_cnt >= c_quota THEN
        IF p_demote_id IS NULL THEN
            SELECT d.doc_id INTO v_demote
            FROM legal_document d
            LEFT JOIN imposed_penalty ip ON ip.doc_id = d.doc_id AND ip.penalty_type_id = v_fine_type
            WHERE d.officer_id = v_officer AND d.is_actual = 2
            GROUP BY d.doc_id, d.drawn_dt
            ORDER BY COALESCE(SUM(ip.penalty_size), 0) ASC, d.drawn_dt ASC
            LIMIT 1;
        ELSE
            SELECT COUNT(*) INTO v_cnt
            FROM legal_document
            WHERE doc_id = p_demote_id AND officer_id = v_officer AND is_actual = 2;
            IF v_cnt = 0 THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Документ для зняття статусу не є привілейованим документом цього патрульного';
            END IF;
            SET v_demote = p_demote_id;
        END IF;

        UPDATE legal_document SET is_actual = 1 WHERE doc_id = v_demote;
    END IF;

    UPDATE legal_document SET is_actual = 2 WHERE doc_id = p_doc_id;

    -- контроль результату: квоту перевищено - усе скасовуємо
    SELECT COUNT(*) INTO v_cnt
    FROM legal_document WHERE officer_id = v_officer AND is_actual = 2;
    IF v_cnt > c_quota THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Квоту привілейованих документів перевищено';
    END IF;

    INSERT INTO operation_journal (op_code, description, db_user)
    VALUES ('SET_PRIVILEGED_EXCL',
            CONCAT('Документ ', p_doc_id, ' став привілейованим',
                   IF(v_demote IS NULL, '', CONCAT('; статус знято з документа ', v_demote))),
            USER());

    COMMIT;
    SET p_result = CONCAT('OK: документ ', p_doc_id, ' привілейований',
                          IF(v_demote IS NULL, '', CONCAT('; статус знято з документа ', v_demote)));
END$$

-- ---------------------------------------------------------------------
-- Завдання 4б. Те саме для багатокористувацького режиму (ізоляція за
-- замовчуванням REPEATABLE READ). Песимістичне блокування: спершу блокуємо
-- усі рядки документів цього патрульного (SELECT ... FOR UPDATE), тож друга
-- така сама операція чекає завершення першої і бачить уже новий стан.
-- Блокуючі читання читають актуальні дані, а не знімок транзакції.
-- ---------------------------------------------------------------------
CREATE DEFINER = 'lab5_author'@'localhost'
PROCEDURE pr_set_privileged(
    IN  p_doc_id    INT UNSIGNED,
    IN  p_demote_id INT UNSIGNED,
    OUT p_result    VARCHAR(200)
)
MODIFIES SQL DATA
SQL SECURITY DEFINER
BEGIN
    DECLARE c_quota     INT DEFAULT 3;
    DECLARE v_officer   INT UNSIGNED DEFAULT NULL;
    DECLARE v_actual    TINYINT      DEFAULT NULL;
    DECLARE v_cnt       INT          DEFAULT 0;
    DECLARE v_demote    INT UNSIGNED DEFAULT NULL;
    DECLARE v_fine_type INT UNSIGNED DEFAULT NULL;
    DECLARE v_kod       CHAR(5)      DEFAULT NULL;
    DECLARE v_msg       TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_kod = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO error_log (op_code, sqlstate_code, message, db_user)
        VALUES ('SET_PRIVILEGED', v_kod, v_msg, USER());
        COMMIT;
        SET p_result = LEFT(CONCAT('ПОМИЛКА: ', v_msg), 200);
    END;

    START TRANSACTION;

    SELECT penalty_type_id INTO v_fine_type FROM penalty_type WHERE penalty_name = 'Штраф';

    -- чий це документ (без блокування, лише щоб знати, що блокувати)
    SELECT officer_id INTO v_officer FROM legal_document WHERE doc_id = p_doc_id;
    IF v_officer IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Документ не знайдено';
    END IF;

    -- один оператор блокує всі документи патрульного в порядку індексу:
    -- однаковий порядок блокувань у всіх сеансах не дає виникнути deadlock
    SELECT COUNT(*) INTO v_cnt FROM legal_document WHERE officer_id = v_officer FOR UPDATE;

    -- після блокування читаємо актуальний стан документа
    SELECT is_actual INTO v_actual FROM legal_document WHERE doc_id = p_doc_id FOR UPDATE;
    IF v_actual = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Неактуальний документ не може бути привілейованим';
    END IF;
    IF v_actual = 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Документ уже привілейований';
    END IF;

    SELECT COUNT(*) INTO v_cnt
    FROM legal_document WHERE officer_id = v_officer AND is_actual = 2 FOR UPDATE;

    IF v_cnt >= c_quota THEN
        IF p_demote_id IS NULL THEN
            SELECT d.doc_id INTO v_demote
            FROM legal_document d
            LEFT JOIN imposed_penalty ip ON ip.doc_id = d.doc_id AND ip.penalty_type_id = v_fine_type
            WHERE d.officer_id = v_officer AND d.is_actual = 2
            GROUP BY d.doc_id, d.drawn_dt
            ORDER BY COALESCE(SUM(ip.penalty_size), 0) ASC, d.drawn_dt ASC
            LIMIT 1;
        ELSE
            SELECT COUNT(*) INTO v_cnt
            FROM legal_document
            WHERE doc_id = p_demote_id AND officer_id = v_officer AND is_actual = 2;
            IF v_cnt = 0 THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Документ для зняття статусу не є привілейованим документом цього патрульного';
            END IF;
            SET v_demote = p_demote_id;
        END IF;

        UPDATE legal_document SET is_actual = 1 WHERE doc_id = v_demote;
    END IF;

    UPDATE legal_document SET is_actual = 2 WHERE doc_id = p_doc_id;

    SELECT COUNT(*) INTO v_cnt
    FROM legal_document WHERE officer_id = v_officer AND is_actual = 2;
    IF v_cnt > c_quota THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Квоту привілейованих документів перевищено';
    END IF;

    INSERT INTO operation_journal (op_code, description, db_user)
    VALUES ('SET_PRIVILEGED',
            CONCAT('Документ ', p_doc_id, ' став привілейованим',
                   IF(v_demote IS NULL, '', CONCAT('; статус знято з документа ', v_demote))),
            USER());

    COMMIT;
    SET p_result = CONCAT('OK: документ ', p_doc_id, ' привілейований',
                          IF(v_demote IS NULL, '', CONCAT('; статус знято з документа ', v_demote)));
END$$

-- ---------------------------------------------------------------------
-- Завдання 4б (додатково). Оптимістичне блокування: рядки під час читання
-- не блокуємо, а в самому UPDATE перевіряємо, що статус ще той, який ми
-- прочитали (is_actual = 2 у того, кому знімаємо, і 1 у того, кому даємо).
-- Якщо змінено 0 рядків, статус уже змінив інший користувач: конфлікт, відкат.
-- ---------------------------------------------------------------------
CREATE DEFINER = 'lab5_author'@'localhost'
PROCEDURE pr_set_privileged_opt(
    IN  p_doc_id    INT UNSIGNED,
    IN  p_demote_id INT UNSIGNED,
    OUT p_result    VARCHAR(200)
)
MODIFIES SQL DATA
SQL SECURITY DEFINER
BEGIN
    DECLARE c_quota     INT DEFAULT 3;
    DECLARE v_officer   INT UNSIGNED DEFAULT NULL;
    DECLARE v_actual    TINYINT      DEFAULT NULL;
    DECLARE v_cnt       INT          DEFAULT 0;
    DECLARE v_demote    INT UNSIGNED DEFAULT NULL;
    DECLARE v_fine_type INT UNSIGNED DEFAULT NULL;
    DECLARE v_kod       CHAR(5)      DEFAULT NULL;
    DECLARE v_msg       TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_kod = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO error_log (op_code, sqlstate_code, message, db_user)
        VALUES ('SET_PRIVILEGED_OPT', v_kod, v_msg, USER());
        COMMIT;
        SET p_result = LEFT(CONCAT('ПОМИЛКА: ', v_msg), 200);
    END;

    START TRANSACTION;

    SELECT penalty_type_id INTO v_fine_type FROM penalty_type WHERE penalty_name = 'Штраф';

    -- звичайне читання без блокувань
    SELECT officer_id, is_actual INTO v_officer, v_actual
    FROM legal_document WHERE doc_id = p_doc_id;

    IF v_officer IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Документ не знайдено';
    END IF;
    IF v_actual = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Неактуальний документ не може бути привілейованим';
    END IF;
    IF v_actual = 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Документ уже привілейований';
    END IF;

    SELECT COUNT(*) INTO v_cnt
    FROM legal_document WHERE officer_id = v_officer AND is_actual = 2;

    IF v_cnt >= c_quota THEN
        IF p_demote_id IS NULL THEN
            SELECT d.doc_id INTO v_demote
            FROM legal_document d
            LEFT JOIN imposed_penalty ip ON ip.doc_id = d.doc_id AND ip.penalty_type_id = v_fine_type
            WHERE d.officer_id = v_officer AND d.is_actual = 2
            GROUP BY d.doc_id, d.drawn_dt
            ORDER BY COALESCE(SUM(ip.penalty_size), 0) ASC, d.drawn_dt ASC
            LIMIT 1;
        ELSE
            SELECT COUNT(*) INTO v_cnt
            FROM legal_document
            WHERE doc_id = p_demote_id AND officer_id = v_officer AND is_actual = 2;
            IF v_cnt = 0 THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Документ для зняття статусу не є привілейованим документом цього патрульного';
            END IF;
            SET v_demote = p_demote_id;
        END IF;

        -- умова is_actual = 2 у WHERE і є перевіркою «статус ще не змінено»
        UPDATE legal_document SET is_actual = 1 WHERE doc_id = v_demote AND is_actual = 2;
        IF ROW_COUNT() = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Конфлікт: статус документа, з якого знімали привілей, уже змінив інший користувач';
        END IF;
    END IF;

    UPDATE legal_document SET is_actual = 2 WHERE doc_id = p_doc_id AND is_actual = 1;
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Конфлікт: статус документа уже змінив інший користувач';
    END IF;

    INSERT INTO operation_journal (op_code, description, db_user)
    VALUES ('SET_PRIVILEGED_OPT',
            CONCAT('Документ ', p_doc_id, ' став привілейованим',
                   IF(v_demote IS NULL, '', CONCAT('; статус знято з документа ', v_demote))),
            USER());

    COMMIT;
    SET p_result = CONCAT('OK: документ ', p_doc_id, ' привілейований',
                          IF(v_demote IS NULL, '', CONCAT('; статус знято з документа ', v_demote)));
END$$

DELIMITER ;

-- Перелік процедур і функцій одним запитом
SELECT routine_name, routine_type, is_deterministic, sql_data_access
FROM information_schema.ROUTINES
WHERE routine_schema = DATABASE()
ORDER BY routine_type, routine_name;
