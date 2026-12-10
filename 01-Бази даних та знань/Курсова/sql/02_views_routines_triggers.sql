-- =====================================================================
-- Курсова робота, варіант 7 «Інформаційно-довідникова підсистема аеропорту»
-- Скрипт 2. Представлення (VIEW), збережені процедури, тригери
-- Запускати після 01_create_schema.sql і ДО 03_insert_data.sql
-- (скрипт даних викликає процедуру sp_generate_period)
-- =====================================================================

SET NAMES utf8mb4;
USE airport_db;

-- =====================================================================
-- ПРЕДСТАВЛЕННЯ
-- =====================================================================

-- ---------------------------------------------------------------------
-- v_instance_window - «вікно зайнятості гейту» для кожного виконання рейсу.
-- sched_dt  - плановий момент (дата + час за розкладом);
-- base_dt   - очікуваний момент (якщо є est_time) або плановий;
-- occ_start / occ_end - інтервал, коли рейс займає гейт:
--   виліт  (DEP): з base_dt - 50 хв (підготовка й посадка) до base_dt + 10 хв;
--   приліт (ARR): з base_dt - 15 хв (підхід до стоянки) до base_dt + 40 хв (висадка).
-- Цим представленням користуються і звіти, і алгоритм призначення гейтів.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_instance_window AS
SELECT fi.instance_id,
       fi.flight_id,
       f.flight_number,
       f.direction,
       fi.flight_date,
       TIMESTAMP(fi.flight_date, f.sched_time)                    AS sched_dt,
       COALESCE(fi.est_time, TIMESTAMP(fi.flight_date, f.sched_time)) AS base_dt,
       CASE f.direction
            WHEN 'DEP' THEN COALESCE(fi.est_time, TIMESTAMP(fi.flight_date, f.sched_time)) - INTERVAL 50 MINUTE
            ELSE            COALESCE(fi.est_time, TIMESTAMP(fi.flight_date, f.sched_time)) - INTERVAL 15 MINUTE
       END                                                        AS occ_start,
       CASE f.direction
            WHEN 'DEP' THEN COALESCE(fi.est_time, TIMESTAMP(fi.flight_date, f.sched_time)) + INTERVAL 10 MINUTE
            ELSE            COALESCE(fi.est_time, TIMESTAMP(fi.flight_date, f.sched_time)) + INTERVAL 40 MINUTE
       END                                                        AS occ_end,
       fi.status,
       fi.gate_id,
       fi.aircraft_id,
       am.size_category
FROM flight_instance fi
JOIN flight f               ON f.flight_id  = fi.flight_id
LEFT JOIN aircraft a        ON a.aircraft_id = fi.aircraft_id
LEFT JOIN aircraft_model am ON am.model_id   = a.model_id;

-- ---------------------------------------------------------------------
-- v_board - публічне табло (доступне гостю без входу в систему).
-- Містить лише відкриту інформацію: жодних даних пасажирів.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_board AS
SELECT fi.instance_id,
       fi.flight_date,
       f.direction,
       f.flight_number,
       al.iata_code                               AS airline_code,
       al.name                                    AS airline_name,
       ap.iata_code                               AS airport_code,
       ap.city                                    AS city,
       ap.country                                 AS country,
       TIMESTAMP(fi.flight_date, f.sched_time)    AS sched_dt,
       fi.est_time,
       fi.actual_time,
       fi.status,
       g.gate_code,
       t.terminal_code,
       fi.remark
FROM flight_instance fi
JOIN flight  f   ON f.flight_id   = fi.flight_id
JOIN airline al  ON al.airline_id = f.airline_id
JOIN airport ap  ON ap.airport_id = f.airport_id
LEFT JOIN gate g     ON g.gate_id     = fi.gate_id
LEFT JOIN terminal t ON t.terminal_id = g.terminal_id;

-- ---------------------------------------------------------------------
-- v_punctuality - затримка кожного виконаного рейсу, хв.
-- Рейс вважається вчасним, якщо затримка ≤ 15 хв (стандарт галузі, OTP-15).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_punctuality AS
SELECT fi.instance_id,
       fi.flight_date,
       f.flight_number,
       f.direction,
       f.airline_id,
       fi.status,
       TIMESTAMPDIFF(MINUTE, TIMESTAMP(fi.flight_date, f.sched_time), fi.actual_time) AS delay_min
FROM flight_instance fi
JOIN flight f ON f.flight_id = fi.flight_id
WHERE fi.actual_time IS NOT NULL OR fi.status = 'CANCELLED';

-- ---------------------------------------------------------------------
-- v_load - завантаженість кожного виконання: продано квитків / місць у ПС.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_load AS
SELECT fi.instance_id,
       fi.flight_date,
       f.flight_number,
       f.direction,
       am.seat_capacity,
       COUNT(tk.ticket_id)                                   AS sold,
       SUM(tk.checked_in)                                    AS checked_in,
       ROUND(100 * COUNT(tk.ticket_id) / am.seat_capacity, 1) AS load_pct
FROM flight_instance fi
JOIN flight f               ON f.flight_id   = fi.flight_id
JOIN aircraft a             ON a.aircraft_id = fi.aircraft_id
JOIN aircraft_model am      ON am.model_id   = a.model_id
LEFT JOIN ticket tk         ON tk.instance_id = fi.instance_id
GROUP BY fi.instance_id, fi.flight_date, f.flight_number, f.direction, am.seat_capacity;

-- ---------------------------------------------------------------------
-- v_gate_conflicts - пари рейсів, які одночасно займають той самий гейт.
-- Два інтервали [s1, e1) і [s2, e2) перетинаються, якщо s1 < e2 і s2 < e1.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_gate_conflicts AS
SELECT a.flight_date,
       g.gate_code,
       a.flight_number AS flight_1, a.occ_start AS start_1, a.occ_end AS end_1,
       b.flight_number AS flight_2, b.occ_start AS start_2, b.occ_end AS end_2
FROM v_instance_window a
JOIN v_instance_window b
     ON  a.gate_id = b.gate_id
     AND a.instance_id < b.instance_id
     AND a.occ_start < b.occ_end
     AND b.occ_start < a.occ_end
JOIN gate g ON g.gate_id = a.gate_id
WHERE a.status <> 'CANCELLED' AND b.status <> 'CANCELLED';

-- ---------------------------------------------------------------------
-- v_passenger_masked - пасажири з маскованими персональними даними
-- (для ролей, яким повний номер паспорта не потрібен)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_passenger_masked AS
SELECT passenger_id,
       last_name,
       first_name,
       CONCAT(LEFT(passport_no, 2), REPEAT('*', CHAR_LENGTH(passport_no) - 4), RIGHT(passport_no, 2)) AS passport_masked,
       YEAR(birth_date) AS birth_year
FROM passenger;

-- =====================================================================
-- ЗБЕРЕЖЕНІ ПРОЦЕДУРИ
-- =====================================================================
DROP PROCEDURE IF EXISTS sp_generate_day;
DROP PROCEDURE IF EXISTS sp_generate_period;
DROP PROCEDURE IF EXISTS sp_airline_punctuality;

DELIMITER //

-- ---------------------------------------------------------------------
-- sp_generate_day(p_date) - автоматизація: формує добовий план рейсів
-- (рядки R9) з розкладу R7 + R8 на задану дату.
-- Рейс потрапляє в план, якщо дата в межах [valid_from; valid_to] і
-- день тижня дати є серед днів виконання рейсу.
-- Борт підставляється той самий, що виконував цей рейс востаннє раніше
-- (диспетчер може змінити). Наявні рядки не дублюються (NOT EXISTS).
-- Повертає кількість створених рядків.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_generate_day(IN p_date DATE)
BEGIN
    INSERT INTO flight_instance (flight_id, flight_date, aircraft_id, status)
    SELECT f.flight_id,
           p_date,
           (SELECT prev.aircraft_id
              FROM flight_instance prev
             WHERE prev.flight_id = f.flight_id
               AND prev.flight_date < p_date
               AND prev.aircraft_id IS NOT NULL
             ORDER BY prev.flight_date DESC
             LIMIT 1),
           'SCHEDULED'
    FROM flight f
    JOIN flight_day fd ON fd.flight_id = f.flight_id
                      AND fd.day_of_week = WEEKDAY(p_date) + 1   -- WEEKDAY: 0 = пн
    WHERE p_date BETWEEN f.valid_from AND f.valid_to
      AND NOT EXISTS (SELECT 1 FROM flight_instance x
                       WHERE x.flight_id = f.flight_id AND x.flight_date = p_date);

    SELECT p_date AS generated_for, ROW_COUNT() AS rows_created;
END //

-- ---------------------------------------------------------------------
-- sp_generate_period(p_from, p_to) - те саме для діапазону дат (цикл WHILE)
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_generate_period(IN p_from DATE, IN p_to DATE)
BEGIN
    DECLARE d DATE DEFAULT p_from;
    DECLARE total INT DEFAULT 0;
    IF p_to < p_from THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Кінець періоду раніше за початок';
    END IF;
    WHILE d <= p_to DO
        INSERT INTO flight_instance (flight_id, flight_date, aircraft_id, status)
        SELECT f.flight_id, d,
               (SELECT prev.aircraft_id FROM flight_instance prev
                 WHERE prev.flight_id = f.flight_id AND prev.flight_date < d
                   AND prev.aircraft_id IS NOT NULL
                 ORDER BY prev.flight_date DESC LIMIT 1),
               'SCHEDULED'
        FROM flight f
        JOIN flight_day fd ON fd.flight_id = f.flight_id AND fd.day_of_week = WEEKDAY(d) + 1
        WHERE d BETWEEN f.valid_from AND f.valid_to
          AND NOT EXISTS (SELECT 1 FROM flight_instance x
                           WHERE x.flight_id = f.flight_id AND x.flight_date = d);
        SET total = total + ROW_COUNT();
        SET d = d + INTERVAL 1 DAY;
    END WHILE;
    SELECT p_from AS period_from, p_to AS period_to, total AS rows_created;
END //

-- ---------------------------------------------------------------------
-- sp_airline_punctuality(p_from, p_to) - аналітичний звіт:
-- пунктуальність авіакомпаній за період з рангом (віконна функція RANK).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_airline_punctuality(IN p_from DATE, IN p_to DATE)
BEGIN
    SELECT al.name                                              AS airline,
           COUNT(*)                                             AS flights,
           SUM(p.status = 'CANCELLED')                          AS cancelled,
           SUM(p.delay_min <= 15)                               AS on_time,
           ROUND(100 * SUM(p.delay_min <= 15)
                 / NULLIF(SUM(p.status <> 'CANCELLED'), 0), 1)  AS otp15_pct,
           ROUND(AVG(GREATEST(p.delay_min, 0)), 1)              AS avg_delay_min,
           MAX(p.delay_min)                                     AS max_delay_min,
           RANK() OVER (ORDER BY SUM(p.delay_min <= 15)
                        / NULLIF(SUM(p.status <> 'CANCELLED'), 0) DESC) AS place
    FROM v_punctuality p
    JOIN airline al ON al.airline_id = p.airline_id
    WHERE p.flight_date BETWEEN p_from AND p_to
    GROUP BY al.airline_id, al.name
    ORDER BY place, airline;
END //

-- =====================================================================
-- ТРИГЕРИ
-- =====================================================================
DROP TRIGGER IF EXISTS trg_instance_bi //
DROP TRIGGER IF EXISTS trg_instance_bu //
DROP TRIGGER IF EXISTS trg_instance_au //
DROP TRIGGER IF EXISTS trg_ticket_bi //

-- ---------------------------------------------------------------------
-- Перевірки цілісності для R9, яких не виразити через CHECK
-- (CHECK у MySQL не може звертатися до інших таблиць):
--  1) статус має відповідати напряму рейсу (DEPARTED лише для вильоту,
--     EXPECTED/LANDED лише для прильоту);
--  2) гейт має бути активним;
--  3) літак має вміщатися на гейт (категорія ПС ≤ max_size гейту).
-- Одна логіка для INSERT і UPDATE.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_instance_bi BEFORE INSERT ON flight_instance
FOR EACH ROW
BEGIN
    DECLARE v_dir  VARCHAR(3);
    DECLARE v_size CHAR(1);
    DECLARE v_gmax CHAR(1);
    DECLARE v_gact BOOLEAN;

    SELECT direction INTO v_dir FROM flight WHERE flight_id = NEW.flight_id;
    IF (v_dir = 'DEP' AND NEW.status IN ('EXPECTED','LANDED'))
       OR (v_dir = 'ARR' AND NEW.status IN ('CHECKIN','BOARDING','DEPARTED')) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Статус не відповідає напряму рейсу';
    END IF;

    IF NEW.gate_id IS NOT NULL THEN
        SELECT max_size, is_active INTO v_gmax, v_gact FROM gate WHERE gate_id = NEW.gate_id;
        IF NOT v_gact THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Гейт неактивний';
        END IF;
        IF NEW.aircraft_id IS NOT NULL THEN
            SELECT am.size_category INTO v_size
              FROM aircraft a JOIN aircraft_model am ON am.model_id = a.model_id
             WHERE a.aircraft_id = NEW.aircraft_id;
            IF v_size > v_gmax THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Повітряне судно завелике для цього гейту';
            END IF;
        END IF;
    END IF;
END //

CREATE TRIGGER trg_instance_bu BEFORE UPDATE ON flight_instance
FOR EACH ROW
BEGIN
    DECLARE v_dir  VARCHAR(3);
    DECLARE v_size CHAR(1);
    DECLARE v_gmax CHAR(1);
    DECLARE v_gact BOOLEAN;

    SELECT direction INTO v_dir FROM flight WHERE flight_id = NEW.flight_id;
    IF (v_dir = 'DEP' AND NEW.status IN ('EXPECTED','LANDED'))
       OR (v_dir = 'ARR' AND NEW.status IN ('CHECKIN','BOARDING','DEPARTED')) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Статус не відповідає напряму рейсу';
    END IF;

    -- перевіряємо гейт, лише якщо змінився гейт або борт
    IF NEW.gate_id IS NOT NULL
       AND (NOT (NEW.gate_id <=> OLD.gate_id) OR NOT (NEW.aircraft_id <=> OLD.aircraft_id)) THEN
        SELECT max_size, is_active INTO v_gmax, v_gact FROM gate WHERE gate_id = NEW.gate_id;
        IF NOT v_gact THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Гейт неактивний';
        END IF;
        IF NEW.aircraft_id IS NOT NULL THEN
            SELECT am.size_category INTO v_size
              FROM aircraft a JOIN aircraft_model am ON am.model_id = a.model_id
             WHERE a.aircraft_id = NEW.aircraft_id;
            IF v_size > v_gmax THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Повітряне судно завелике для цього гейту';
            END IF;
        END IF;
    END IF;
END //

-- ---------------------------------------------------------------------
-- Аудит: кожна зміна статусу, гейту, очікуваного чи фактичного часу
-- записується в журнал. Хто змінив - береться із сесійної змінної
-- @app_user_id, яку веб-застосунок встановлює після входу користувача.
-- Зміни напряму через консоль MySQL теж потрапляють у журнал (user_id = NULL).
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_instance_au AFTER UPDATE ON flight_instance
FOR EACH ROW
BEGIN
    DECLARE v_det VARCHAR(500) DEFAULT '';
    IF NOT (NEW.status <=> OLD.status) THEN
        SET v_det = CONCAT(v_det, 'status: ', OLD.status, ' -> ', NEW.status, '; ');
    END IF;
    IF NOT (NEW.gate_id <=> OLD.gate_id) THEN
        SET v_det = CONCAT(v_det, 'gate_id: ', IFNULL(OLD.gate_id, 'NULL'), ' -> ', IFNULL(NEW.gate_id, 'NULL'), '; ');
    END IF;
    IF NOT (NEW.est_time <=> OLD.est_time) THEN
        SET v_det = CONCAT(v_det, 'est_time: ', IFNULL(OLD.est_time, 'NULL'), ' -> ', IFNULL(NEW.est_time, 'NULL'), '; ');
    END IF;
    IF NOT (NEW.actual_time <=> OLD.actual_time) THEN
        SET v_det = CONCAT(v_det, 'actual_time: ', IFNULL(OLD.actual_time, 'NULL'), ' -> ', IFNULL(NEW.actual_time, 'NULL'), '; ');
    END IF;
    IF v_det <> '' THEN
        INSERT INTO audit_log (user_id, action, table_name, record_id, details)
        VALUES (@app_user_id, 'FLIGHT_UPDATE', 'flight_instance', NEW.instance_id, v_det);
    END IF;
END //

-- ---------------------------------------------------------------------
-- Продаж квитка: не можна на скасований чи вже виконаний рейс
-- і не можна продати більше квитків, ніж місць у призначеному ПС.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_ticket_bi BEFORE INSERT ON ticket
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE v_cap    INT;
    DECLARE v_sold   INT;

    SELECT fi.status, am.seat_capacity INTO v_status, v_cap
      FROM flight_instance fi
      LEFT JOIN aircraft a        ON a.aircraft_id = fi.aircraft_id
      LEFT JOIN aircraft_model am ON am.model_id   = a.model_id
     WHERE fi.instance_id = NEW.instance_id;

    IF v_status IN ('CANCELLED','DEPARTED','LANDED') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Рейс скасовано або вже виконано: продаж закрито';
    END IF;

    IF v_cap IS NOT NULL THEN
        SELECT COUNT(*) INTO v_sold FROM ticket WHERE instance_id = NEW.instance_id;
        IF v_sold >= v_cap THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Усі місця на рейс продано';
        END IF;
    END IF;
END //

DELIMITER ;

SHOW FULL TABLES WHERE Table_type = 'VIEW';
SHOW PROCEDURE STATUS WHERE Db = 'airport_db';
SELECT trigger_name, action_timing, event_manipulation, event_object_table
  FROM information_schema.triggers WHERE trigger_schema = 'airport_db';
