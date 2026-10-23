-- =====================================================================
-- Лабораторна №2, варіант 7 (версія v2 — за оновленою Лабораторною №1)
-- БД "Управління патрульної поліції в області": 11 відношень у НФБК
-- Скрипт 1: створення бази даних і таблиць (DDL). СУБД: MySQL 8.4, InnoDB.
-- Нумерація R1–R11 і номери атрибутів — як у звіті до Лабораторної №1.
-- =====================================================================
SET NAMES utf8mb4;

-- Нова база з окремим ім'ям, щоб не зачепити першу версію (patrol_police).
DROP DATABASE IF EXISTS patrol_police_v2;
CREATE DATABASE patrol_police_v2 CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE patrol_police_v2;

-- Порядок: спочатку "батьківські" таблиці, потім дочірні.
-- Особливість: R1 і R2 посилаються одна на одну (патрульний -> підрозділ,
-- підрозділ -> командир). Тому R2 створюємо БЕЗ зовнішнього ключа командира,
-- а ключ додаємо командою ALTER TABLE після створення R1.

-- R2. Підрозділ (атрибути 8-12)
CREATE TABLE unit (
    unit_id       INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '8 ID_підрозділу (PK)',
    unit_name     VARCHAR(100) NOT NULL COMMENT '9 Назва підрозділу (AK)',
    unit_addr     VARCHAR(150) NOT NULL COMMENT '10 Адреса підрозділу',
    duty_phone    VARCHAR(20)  NOT NULL COMMENT '11 Телефон чергової частини',
    commander_id  INT UNSIGNED NULL     COMMENT '12 ID_командира (FK -> R1), може бути NULL',
    PRIMARY KEY (unit_id),
    UNIQUE KEY uq_unit_name (unit_name)
) ENGINE=InnoDB;

-- R1. Патрульний (атрибути 1-7)
CREATE TABLE patrol_officer (
    officer_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '1 ID_патрульного (PK)',
    badge_number  VARCHAR(12)  NOT NULL COMMENT '2 Номер жетона (AK)',
    full_name     VARCHAR(100) NOT NULL COMMENT '3 ПІБ',
    rank_name     VARCHAR(40)  NOT NULL COMMENT '4 Звання',
    birth_date    DATE         NOT NULL COMMENT '5 Дата народження',
    phone         VARCHAR(20)  NULL     COMMENT '6 Телефон',
    unit_id       INT UNSIGNED NOT NULL COMMENT '7 ID_підрозділу (FK -> R2)',
    PRIMARY KEY (officer_id),
    UNIQUE KEY uq_officer_badge (badge_number),
    CONSTRAINT fk_officer_unit FOREIGN KEY (unit_id) REFERENCES unit (unit_id)
) ENGINE=InnoDB;

-- Додаємо зворотне посилання R2 -> R1 (командир підрозділу)
ALTER TABLE unit
    ADD CONSTRAINT fk_unit_commander FOREIGN KEY (commander_id)
    REFERENCES patrol_officer (officer_id);

-- R3. Модель автомобіля (атрибути 13-15)
CREATE TABLE car_model (
    model_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '13 ID_моделі (PK)',
    brand       VARCHAR(40)  NOT NULL COMMENT '14 Марка (AK, частина складеного ключа)',
    model_name  VARCHAR(40)  NOT NULL COMMENT '15 Назва моделі (AK, частина складеного ключа)',
    PRIMARY KEY (model_id),
    UNIQUE KEY uq_car_model (brand, model_name)
) ENGINE=InnoDB;

-- R4. Автомобіль (атрибути 16-20)
CREATE TABLE vehicle (
    vehicle_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '16 ID_автомобіля (PK)',
    plate_number  VARCHAR(12)  NOT NULL COMMENT '17 Державний номер (AK)',
    model_id      INT UNSIGNED NOT NULL COMMENT '18 ID_моделі (FK -> R3)',
    year_made     SMALLINT UNSIGNED NOT NULL COMMENT '19 Рік випуску',
    unit_id       INT UNSIGNED NOT NULL COMMENT '20 ID_підрозділу (FK -> R2)',
    PRIMARY KEY (vehicle_id),
    UNIQUE KEY uq_vehicle_plate (plate_number),
    CONSTRAINT chk_vehicle_year CHECK (year_made BETWEEN 1990 AND 2100),
    CONSTRAINT fk_vehicle_model FOREIGN KEY (model_id) REFERENCES car_model (model_id),
    CONSTRAINT fk_vehicle_unit  FOREIGN KEY (unit_id)  REFERENCES unit (unit_id)
) ENGINE=InnoDB;

-- R5. Наряд (атрибути 21-25). Дата й час в одному атрибуті (DATETIME),
-- бо наряд може завершитися наступної доби.
CREATE TABLE shift (
    shift_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '21 ID_наряду (PK)',
    vehicle_id  INT UNSIGNED NOT NULL COMMENT '22 ID_автомобіля (FK -> R4)',
    unit_id     INT UNSIGNED NOT NULL COMMENT '23 ID_підрозділу (FK -> R2)',
    start_dt    DATETIME     NOT NULL COMMENT '24 Початок наряду',
    end_dt      DATETIME     NOT NULL COMMENT '25 Кінець наряду',
    PRIMARY KEY (shift_id),
    CONSTRAINT chk_shift_time CHECK (end_dt > start_dt),            -- обмеження (в)
    CONSTRAINT fk_shift_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id),
    CONSTRAINT fk_shift_unit    FOREIGN KEY (unit_id)    REFERENCES unit (unit_id)
) ENGINE=InnoDB;

-- R6. Склад наряду (атрибути 26-29)
CREATE TABLE shift_crew (
    crew_id     INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '26 ID_складу (PK)',
    shift_id    INT UNSIGNED NOT NULL COMMENT '27 ID_наряду (FK -> R5, AK)',
    officer_id  INT UNSIGNED NOT NULL COMMENT '28 ID_патрульного (FK -> R1, AK)',
    crew_role   ENUM('старший','молодший') NOT NULL COMMENT '29 Роль у наряді',
    PRIMARY KEY (crew_id),
    UNIQUE KEY uq_crew_shift_officer (shift_id, officer_id),         -- складений AK (27, 28)
    CONSTRAINT fk_crew_shift   FOREIGN KEY (shift_id)   REFERENCES shift (shift_id),
    CONSTRAINT fk_crew_officer FOREIGN KEY (officer_id) REFERENCES patrol_officer (officer_id)
) ENGINE=InnoDB;

-- R7. Категорія звернення (атрибути 30-32)
CREATE TABLE call_category (
    category_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '30 ID_категорії (PK)',
    category_name  VARCHAR(80)  NOT NULL COMMENT '31 Назва категорії (AK)',
    description    VARCHAR(255) NULL     COMMENT '32 Опис категорії',
    PRIMARY KEY (category_id),
    UNIQUE KEY uq_category_name (category_name)
) ENGINE=InnoDB;

-- R8. Виклик (атрибути 33-39). call — зарезервоване слово, тому incident_call.
CREATE TABLE incident_call (
    call_id      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '33 ID_виклику (PK)',
    shift_id     INT UNSIGNED NULL     COMMENT '34 ID_наряду (FK -> R5), NULL = наряд ще не призначено',
    category_id  INT UNSIGNED NOT NULL COMMENT '35 ID_категорії (FK -> R7)',
    received_dt  DATETIME     NOT NULL COMMENT '36 Дата і час надходження',
    arrived_dt   DATETIME     NULL     COMMENT '37 Дата і час прибуття наряду',
    address      VARCHAR(150) NOT NULL COMMENT '38 Адреса виклику',
    description  VARCHAR(255) NULL     COMMENT '39 Опис виклику',
    PRIMARY KEY (call_id),
    CONSTRAINT chk_call_time CHECK (arrived_dt IS NULL OR arrived_dt >= received_dt),
    CONSTRAINT fk_call_shift    FOREIGN KEY (shift_id)    REFERENCES shift (shift_id),
    CONSTRAINT fk_call_category FOREIGN KEY (category_id) REFERENCES call_category (category_id)
) ENGINE=InnoDB;

-- R9. Стаття (атрибути 40-45): ключ — пара (кодекс, номер статті)
CREATE TABLE article (
    article_id      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '40 ID_статті (PK)',
    code            ENUM('КУпАП','ККУ') NOT NULL COMMENT '41 Кодекс (AK)',
    article_number  VARCHAR(20)   NOT NULL COMMENT '42 Номер статті (AK)',
    article_title   VARCHAR(200)  NOT NULL COMMENT '43 Назва статті',
    fine_min        DECIMAL(10,2) NOT NULL COMMENT '44 Штраф мінімальний, грн',
    fine_max        DECIMAL(10,2) NOT NULL COMMENT '45 Штраф максимальний, грн',
    PRIMARY KEY (article_id),
    UNIQUE KEY uq_article_code_num (code, article_number),
    CONSTRAINT chk_article_fine CHECK (fine_min >= 0 AND fine_min <= fine_max)
) ENGINE=InnoDB;

-- R10. Порушник (атрибути 46-52). Серія документа може бути NULL (ID-картка).
CREATE TABLE offender (
    offender_id  INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '46 ID_порушника (PK)',
    full_name    VARCHAR(100) NOT NULL COMMENT '47 ПІБ',
    birth_date   DATE         NOT NULL COMMENT '48 Дата народження',
    address      VARCHAR(150) NULL     COMMENT '49 Адреса',
    doc_type     ENUM('паспорт','ID-картка','посвідчення водія') NOT NULL COMMENT '50 Тип документа (AK)',
    doc_series   VARCHAR(5)   NULL     COMMENT '51 Серія документа (AK), у ID-картки немає',
    doc_number   VARCHAR(9)   NOT NULL COMMENT '52 Номер документа (AK)',
    PRIMARY KEY (offender_id),
    UNIQUE KEY uq_offender_doc (doc_type, doc_series, doc_number)
) ENGINE=InnoDB;

-- R11. Протокол (атрибути 53-61)
CREATE TABLE protocol (
    protocol_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '53 ID_протоколу (PK)',
    form_number    VARCHAR(16)  NOT NULL COMMENT '54 Серія і номер бланка (AK)',
    call_id        INT UNSIGNED NOT NULL COMMENT '55 ID_виклику (FK -> R8)',
    officer_id     INT UNSIGNED NOT NULL COMMENT '56 ID_патрульного, що склав (FK -> R1)',
    article_id     INT UNSIGNED NOT NULL COMMENT '57 ID_статті (FK -> R9)',
    offender_id    INT UNSIGNED NOT NULL COMMENT '58 ID_порушника (FK -> R10)',
    drawn_dt       DATETIME     NOT NULL COMMENT '59 Дата і час складання',
    fine_amount    DECIMAL(10,2) NOT NULL DEFAULT 0.00 COMMENT '60 Сума штрафу, грн',
    review_status  ENUM('складено','на розгляді','розглянуто','оскаржено')
                   NOT NULL DEFAULT 'складено' COMMENT '61 Статус розгляду',
    PRIMARY KEY (protocol_id),
    UNIQUE KEY uq_protocol_form (form_number),
    CONSTRAINT chk_protocol_fine CHECK (fine_amount >= 0),
    CONSTRAINT fk_protocol_call     FOREIGN KEY (call_id)     REFERENCES incident_call (call_id),
    CONSTRAINT fk_protocol_officer  FOREIGN KEY (officer_id)  REFERENCES patrol_officer (officer_id),
    CONSTRAINT fk_protocol_article  FOREIGN KEY (article_id)  REFERENCES article (article_id),
    CONSTRAINT fk_protocol_offender FOREIGN KEY (offender_id) REFERENCES offender (offender_id)
) ENGINE=InnoDB;

-- Перевірка результату
SHOW TABLES;
DESCRIBE unit;
DESCRIBE patrol_officer;
DESCRIBE car_model;
DESCRIBE vehicle;
DESCRIBE shift;
DESCRIBE shift_crew;
DESCRIBE call_category;
DESCRIBE incident_call;
DESCRIBE article;
DESCRIBE offender;
DESCRIBE protocol;
