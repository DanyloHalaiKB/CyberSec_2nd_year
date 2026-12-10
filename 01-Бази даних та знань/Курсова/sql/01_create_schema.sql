-- =====================================================================
-- Курсова робота з дисципліни «Бази даних та знань», варіант 7
-- «Інформаційно-довідникова підсистема аеропорту»
-- Скрипт 1. Створення бази даних і таблиць (DDL)
-- СУБД: MySQL 8.4 (сумісно з 8.0), рушій InnoDB, кодування utf8mb4
-- Номери R1-R13 відповідають розділу 3 пояснювальної записки
-- =====================================================================

SET NAMES utf8mb4;

-- Повторний запуск скрипта створює БД «з нуля»
DROP DATABASE IF EXISTS airport_db;
CREATE DATABASE airport_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;
USE airport_db;

-- Порядок створення: спочатку батьківські таблиці (на які посилаються),
-- потім дочірні (ті, що містять зовнішні ключі).

-- ---------------------------------------------------------------------
-- R1. Авіакомпанія
-- ---------------------------------------------------------------------
CREATE TABLE airline (
    airline_id  SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор авіакомпанії (PK)',
    iata_code   CHAR(2)      NOT NULL COMMENT 'Код IATA, напр. PS (AK)',
    name        VARCHAR(100) NOT NULL COMMENT 'Назва авіакомпанії (AK)',
    country     VARCHAR(60)  NOT NULL COMMENT 'Країна реєстрації',
    phone       VARCHAR(20)  NULL     COMMENT 'Телефон представництва в аеропорту',
    website     VARCHAR(120) NULL     COMMENT 'Офіційний сайт',
    PRIMARY KEY (airline_id),
    UNIQUE KEY uq_airline_iata (iata_code),
    UNIQUE KEY uq_airline_name (name),
    CONSTRAINT chk_airline_iata CHECK (iata_code REGEXP '^[A-Z0-9]{2}$')
) ENGINE=InnoDB COMMENT='R1. Авіакомпанії, що виконують рейси через аеропорт';

-- ---------------------------------------------------------------------
-- R2. Модель повітряного судна (ПС)
-- size_category - літера коду аеродрому ICAO (B < C < D < E < F):
-- визначає, до якого гейту (стоянки) може стати літак
-- ---------------------------------------------------------------------
CREATE TABLE aircraft_model (
    model_id       SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор моделі (PK)',
    manufacturer   VARCHAR(60) NOT NULL COMMENT 'Виробник',
    model_name     VARCHAR(60) NOT NULL COMMENT 'Назва моделі (AK разом із виробником)',
    seat_capacity  SMALLINT UNSIGNED NOT NULL COMMENT 'Кількість пасажирських місць',
    size_category  CHAR(1)     NOT NULL COMMENT 'Категорія розміру ПС за ICAO (B-F)',
    PRIMARY KEY (model_id),
    UNIQUE KEY uq_model (manufacturer, model_name),
    CONSTRAINT chk_model_seats CHECK (seat_capacity BETWEEN 1 AND 900),
    CONSTRAINT chk_model_size  CHECK (size_category IN ('B','C','D','E','F'))
) ENGINE=InnoDB COMMENT='R2. Моделі повітряних суден';

-- ---------------------------------------------------------------------
-- R3. Повітряне судно (конкретний борт)
-- ---------------------------------------------------------------------
CREATE TABLE aircraft (
    aircraft_id  SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор борту (PK)',
    reg_number   VARCHAR(10) NOT NULL COMMENT 'Реєстраційний номер, напр. UR-PSA (AK)',
    model_id     SMALLINT UNSIGNED NOT NULL COMMENT 'Модель (FK -> R2)',
    airline_id   SMALLINT UNSIGNED NOT NULL COMMENT 'Авіакомпанія-експлуатант (FK -> R1)',
    built_year   SMALLINT UNSIGNED NULL COMMENT 'Рік випуску',
    PRIMARY KEY (aircraft_id),
    UNIQUE KEY uq_aircraft_reg (reg_number),
    CONSTRAINT fk_aircraft_model   FOREIGN KEY (model_id)   REFERENCES aircraft_model (model_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_aircraft_airline FOREIGN KEY (airline_id) REFERENCES airline (airline_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_aircraft_reg  CHECK (reg_number REGEXP '^[A-Z0-9]{1,2}-[A-Z0-9]{3,5}$'),
    CONSTRAINT chk_aircraft_year CHECK (built_year IS NULL OR built_year BETWEEN 1960 AND 2030)
) ENGINE=InnoDB COMMENT='R3. Повітряні судна (борти)';

-- ---------------------------------------------------------------------
-- R4. Аеропорт (пункт призначення / відправлення)
-- ---------------------------------------------------------------------
CREATE TABLE airport (
    airport_id  SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор аеропорту (PK)',
    iata_code   CHAR(3)      NOT NULL COMMENT 'Код IATA, напр. WAW (AK)',
    name        VARCHAR(100) NOT NULL COMMENT 'Назва аеропорту',
    city        VARCHAR(60)  NOT NULL COMMENT 'Місто',
    country     VARCHAR(60)  NOT NULL COMMENT 'Країна',
    PRIMARY KEY (airport_id),
    UNIQUE KEY uq_airport_iata (iata_code),
    CONSTRAINT chk_airport_iata CHECK (iata_code REGEXP '^[A-Z]{3}$')
) ENGINE=InnoDB COMMENT='R4. Аеропорти, з якими є регулярне сполучення';

-- ---------------------------------------------------------------------
-- R5. Термінал
-- ---------------------------------------------------------------------
CREATE TABLE terminal (
    terminal_id    TINYINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор терміналу (PK)',
    terminal_code  VARCHAR(3)   NOT NULL COMMENT 'Позначення, напр. A (AK)',
    terminal_name  VARCHAR(80)  NOT NULL COMMENT 'Назва терміналу',
    description    VARCHAR(255) NULL     COMMENT 'Довідкова інформація для пасажирів',
    PRIMARY KEY (terminal_id),
    UNIQUE KEY uq_terminal_code (terminal_code)
) ENGINE=InnoDB COMMENT='R5. Термінали аеропорту';

-- ---------------------------------------------------------------------
-- R6. Гейт (вихід на посадку / місце стоянки)
-- ---------------------------------------------------------------------
CREATE TABLE gate (
    gate_id      SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор гейту (PK)',
    gate_code    VARCHAR(5) NOT NULL COMMENT 'Позначення гейту, напр. A3 (AK)',
    terminal_id  TINYINT UNSIGNED NOT NULL COMMENT 'Термінал (FK -> R5)',
    max_size     CHAR(1)    NOT NULL COMMENT 'Найбільша категорія ПС, яку приймає гейт',
    is_active    BOOLEAN    NOT NULL DEFAULT TRUE COMMENT 'Гейт працює (0 - на ремонті)',
    PRIMARY KEY (gate_id),
    UNIQUE KEY uq_gate_code (gate_code),
    CONSTRAINT fk_gate_terminal FOREIGN KEY (terminal_id) REFERENCES terminal (terminal_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_gate_size CHECK (max_size IN ('B','C','D','E','F'))
) ENGINE=InnoDB COMMENT='R6. Гейти';

-- ---------------------------------------------------------------------
-- R7. Рейс (регулярний рейс за розкладом)
-- direction: DEP - виліт з нашого аеропорту, ARR - приліт до нашого аеропорту;
-- airport_id - інший кінець маршруту (куди летимо / звідки прилітаємо);
-- sched_time - час вильоту (DEP) або прильоту (ARR) за розкладом, місцевий
-- ---------------------------------------------------------------------
CREATE TABLE flight (
    flight_id      SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор рейсу (PK)',
    flight_number  VARCHAR(7)  NOT NULL COMMENT 'Номер рейсу, напр. PS701 (AK)',
    airline_id     SMALLINT UNSIGNED NOT NULL COMMENT 'Авіакомпанія (FK -> R1)',
    direction      ENUM('DEP','ARR') NOT NULL COMMENT 'Виліт / приліт',
    airport_id     SMALLINT UNSIGNED NOT NULL COMMENT 'Аеропорт призначення або відправлення (FK -> R4)',
    sched_time     TIME        NOT NULL COMMENT 'Час за розкладом (у нашому аеропорту)',
    duration_min   SMALLINT UNSIGNED NOT NULL COMMENT 'Тривалість польоту, хв',
    valid_from     DATE        NOT NULL COMMENT 'Розклад діє з',
    valid_to       DATE        NOT NULL COMMENT 'Розклад діє до',
    PRIMARY KEY (flight_id),
    UNIQUE KEY uq_flight_number (flight_number),
    CONSTRAINT fk_flight_airline FOREIGN KEY (airline_id) REFERENCES airline (airline_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_flight_airport FOREIGN KEY (airport_id) REFERENCES airport (airport_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_flight_number   CHECK (flight_number REGEXP '^[A-Z0-9]{2}[0-9]{1,4}[A-Z]?$'),
    CONSTRAINT chk_flight_duration CHECK (duration_min BETWEEN 20 AND 1200),
    CONSTRAINT chk_flight_period   CHECK (valid_to >= valid_from)
) ENGINE=InnoDB COMMENT='R7. Регулярні рейси (розклад)';

-- ---------------------------------------------------------------------
-- R8. Дні виконання рейсу (1 = понеділок ... 7 = неділя)
-- Окрема таблиця замість поля «1.3.5..» - щоб дотриматися 1НФ
-- ---------------------------------------------------------------------
CREATE TABLE flight_day (
    flight_id    SMALLINT UNSIGNED NOT NULL COMMENT 'Рейс (FK -> R7)',
    day_of_week  TINYINT UNSIGNED  NOT NULL COMMENT 'День тижня 1-7',
    PRIMARY KEY (flight_id, day_of_week),
    CONSTRAINT fk_fday_flight FOREIGN KEY (flight_id) REFERENCES flight (flight_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_fday_dow CHECK (day_of_week BETWEEN 1 AND 7)
) ENGINE=InnoDB COMMENT='R8. Дні тижня, у які виконується рейс';

-- ---------------------------------------------------------------------
-- R9. Виконання рейсу на конкретну дату (рядок табло)
-- Плановий момент = flight_date + flight.sched_time (у таблиці не дублюється)
-- ---------------------------------------------------------------------
CREATE TABLE flight_instance (
    instance_id  INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор виконання (PK)',
    flight_id    SMALLINT UNSIGNED NOT NULL COMMENT 'Рейс (FK -> R7)',
    flight_date  DATE        NOT NULL COMMENT 'Дата виконання',
    aircraft_id  SMALLINT UNSIGNED NULL COMMENT 'Призначений борт (FK -> R3), NULL - ще не призначено',
    status       ENUM('SCHEDULED','CHECKIN','BOARDING','DEPARTED',
                      'EXPECTED','LANDED','DELAYED','CANCELLED')
                 NOT NULL DEFAULT 'SCHEDULED' COMMENT 'Статус рейсу на табло',
    est_time     DATETIME    NULL COMMENT 'Очікуваний час (якщо відрізняється від розкладу)',
    actual_time  DATETIME    NULL COMMENT 'Фактичний час вильоту / посадки',
    gate_id      SMALLINT UNSIGNED NULL COMMENT 'Гейт (FK -> R6), NULL - ще не призначено',
    remark       VARCHAR(200) NULL COMMENT 'Примітка для пасажирів',
    PRIMARY KEY (instance_id),
    UNIQUE KEY uq_instance (flight_id, flight_date),
    KEY ix_instance_date (flight_date),
    CONSTRAINT fk_inst_flight   FOREIGN KEY (flight_id)   REFERENCES flight (flight_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_inst_aircraft FOREIGN KEY (aircraft_id) REFERENCES aircraft (aircraft_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_inst_gate     FOREIGN KEY (gate_id)     REFERENCES gate (gate_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='R9. Виконання рейсів на дати';

-- ---------------------------------------------------------------------
-- R10. Пасажир
-- ---------------------------------------------------------------------
CREATE TABLE passenger (
    passenger_id  INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор пасажира (PK)',
    last_name     VARCHAR(50)  NOT NULL COMMENT 'Прізвище (латиницею, як у паспорті)',
    first_name    VARCHAR(50)  NOT NULL COMMENT 'Імʼя',
    passport_no   VARCHAR(12)  NOT NULL COMMENT 'Номер закордонного паспорта (AK)',
    birth_date    DATE         NOT NULL COMMENT 'Дата народження',
    phone         VARCHAR(20)  NULL     COMMENT 'Телефон',
    email         VARCHAR(100) NULL     COMMENT 'Електронна пошта',
    PRIMARY KEY (passenger_id),
    UNIQUE KEY uq_passport (passport_no),
    KEY ix_passenger_name (last_name, first_name),
    CONSTRAINT chk_passport CHECK (passport_no REGEXP '^[A-Z0-9]{6,12}$'),
    CONSTRAINT chk_email    CHECK (email IS NULL OR email LIKE '%_@_%._%')
) ENGINE=InnoDB COMMENT='R10. Пасажири';

-- ---------------------------------------------------------------------
-- R11. Квиток (бронювання пасажира на конкретне виконання рейсу)
-- ---------------------------------------------------------------------
CREATE TABLE ticket (
    ticket_id      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор квитка (PK)',
    ticket_number  CHAR(13)     NOT NULL COMMENT 'Номер електронного квитка, 13 цифр (AK)',
    passenger_id   INT UNSIGNED NOT NULL COMMENT 'Пасажир (FK -> R10)',
    instance_id    INT UNSIGNED NOT NULL COMMENT 'Виконання рейсу (FK -> R9)',
    travel_class   ENUM('ECONOMY','BUSINESS') NOT NULL DEFAULT 'ECONOMY' COMMENT 'Клас обслуговування',
    seat           VARCHAR(4)   NULL COMMENT 'Місце, призначається при реєстрації',
    price          DECIMAL(8,2) NOT NULL COMMENT 'Вартість, EUR',
    baggage_kg     TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Зареєстрований багаж, кг',
    checked_in     BOOLEAN      NOT NULL DEFAULT FALSE COMMENT 'Пасажир пройшов реєстрацію',
    PRIMARY KEY (ticket_id),
    UNIQUE KEY uq_ticket_number (ticket_number),
    UNIQUE KEY uq_ticket_pax_inst (passenger_id, instance_id),
    UNIQUE KEY uq_ticket_seat (instance_id, seat),
    CONSTRAINT fk_ticket_pax  FOREIGN KEY (passenger_id) REFERENCES passenger (passenger_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ticket_inst FOREIGN KEY (instance_id)  REFERENCES flight_instance (instance_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_ticket_number CHECK (ticket_number REGEXP '^[0-9]{13}$'),
    CONSTRAINT chk_ticket_seat   CHECK (seat IS NULL OR seat REGEXP '^[0-9]{1,2}[A-K]$'),
    CONSTRAINT chk_ticket_price  CHECK (price >= 0),
    CONSTRAINT chk_ticket_bag    CHECK (baggage_kg <= 64)
) ENGINE=InnoDB COMMENT='R11. Квитки';

-- ---------------------------------------------------------------------
-- R12. Користувач інформаційної системи (персонал аеропорту)
-- Гість (пасажир на сайті) не автентифікується і в таблиці не зберігається
-- ---------------------------------------------------------------------
CREATE TABLE app_user (
    user_id        SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор користувача (PK)',
    login          VARCHAR(30)  NOT NULL COMMENT 'Логін (AK)',
    password_hash  VARCHAR(255) NOT NULL COMMENT 'Хеш пароля (bcrypt, функція PHP password_hash)',
    full_name      VARCHAR(100) NOT NULL COMMENT 'ПІБ працівника',
    role           ENUM('admin','dispatcher') NOT NULL COMMENT 'Роль у системі',
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE COMMENT 'Обліковий запис активний',
    created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Дата створення',
    PRIMARY KEY (user_id),
    UNIQUE KEY uq_user_login (login),
    CONSTRAINT chk_user_login CHECK (login REGEXP '^[a-z0-9_.]{3,30}$')
) ENGINE=InnoDB COMMENT='R12. Користувачі системи';

-- ---------------------------------------------------------------------
-- R13. Журнал аудиту (хто, що і коли змінив; спроби входу)
-- ---------------------------------------------------------------------
CREATE TABLE audit_log (
    log_id      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Ідентифікатор запису (PK)',
    user_id     SMALLINT UNSIGNED NULL COMMENT 'Користувач (FK -> R12), NULL - невідомий',
    action      VARCHAR(30)  NOT NULL COMMENT 'Дія: LOGIN_OK, LOGIN_FAIL, STATUS_CHANGE ...',
    table_name  VARCHAR(30)  NULL COMMENT 'Таблиця, якої стосується дія',
    record_id   INT UNSIGNED NULL COMMENT 'Ключ зміненого запису',
    details     VARCHAR(500) NULL COMMENT 'Подробиці (старе -> нове значення)',
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Момент події',
    PRIMARY KEY (log_id),
    KEY ix_audit_time (created_at),
    CONSTRAINT fk_audit_user FOREIGN KEY (user_id) REFERENCES app_user (user_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='R13. Журнал аудиту';

SHOW TABLES;
