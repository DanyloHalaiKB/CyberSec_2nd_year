-- =====================================================================
-- Лабораторна №2, варіант 7 — версія v3 (за звітом Лабораторної №1 v2)
-- БД "Управління патрульної поліції в області": 18 відношень у НФБК,
-- 100 атрибутів. Скрипт 1: створення бази даних і таблиць (DDL).
-- СУБД: MySQL 8.4, рушій InnoDB. Номери R1-R18 і атрибутів — як у Lab1 v2.
-- =====================================================================
SET NAMES utf8mb4;

-- Окрема база, щоб не зачепити попередні версії (patrol_police, patrol_police_v2)
DROP DATABASE IF EXISTS patrol_police_v3;
CREATE DATABASE patrol_police_v3 CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE patrol_police_v3;

-- Порядок: спочатку батьківські таблиці, потім дочірні.
-- R1 і R2 посилаються одна на одну (патрульний -> штатний підрозділ,
-- підрозділ -> командир), тому R2 створюємо без FK командира, а FK
-- додаємо командою ALTER TABLE після створення R1.

-- ===================== Організація служби =====================

-- R2. Підрозділ (8-12)
CREATE TABLE unit (
    unit_id       INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '8 ID_підрозділу (PK)',
    unit_name     VARCHAR(100) NOT NULL COMMENT '9 Назва підрозділу (AK)',
    unit_addr     VARCHAR(150) NOT NULL COMMENT '10 Адреса підрозділу',
    duty_phone    VARCHAR(20)  NOT NULL COMMENT '11 Телефон чергової частини',
    commander_id  INT UNSIGNED NULL     COMMENT '12 ID_командира (FK -> R1, рольове), може бути NULL',
    PRIMARY KEY (unit_id),
    UNIQUE KEY uq_unit_name (unit_name)
) ENGINE=InnoDB;

-- R1. Патрульний (1-7)
CREATE TABLE patrol_officer (
    officer_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '1 ID_патрульного (PK)',
    badge_number  VARCHAR(12)  NOT NULL COMMENT '2 Номер жетона (AK)',
    full_name     VARCHAR(100) NOT NULL COMMENT '3 ПІБ',
    rank_name     VARCHAR(40)  NOT NULL COMMENT '4 Звання',
    birth_date    DATE         NOT NULL COMMENT '5 Дата народження',
    phone         VARCHAR(20)  NULL     COMMENT '6 Телефон',
    unit_id       INT UNSIGNED NOT NULL COMMENT '7 ID_підрозділу штатний (FK -> R2, рольове)',
    PRIMARY KEY (officer_id),
    UNIQUE KEY uq_officer_badge (badge_number),
    CONSTRAINT fk_officer_unit FOREIGN KEY (unit_id) REFERENCES unit (unit_id)
) ENGINE=InnoDB;

ALTER TABLE unit
    ADD CONSTRAINT fk_unit_commander FOREIGN KEY (commander_id)
    REFERENCES patrol_officer (officer_id);

-- R3. Модель ТЗ (13-16) — спільний довідник для службових і цивільних ТЗ
CREATE TABLE vehicle_model (
    model_id      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '13 ID_моделі (PK)',
    brand         VARCHAR(40)  NOT NULL COMMENT '14 Марка (AK)',
    model_name    VARCHAR(40)  NOT NULL COMMENT '15 Назва моделі (AK)',
    vehicle_type  VARCHAR(30)  NOT NULL COMMENT '16 Тип ТЗ',
    PRIMARY KEY (model_id),
    UNIQUE KEY uq_vehicle_model (brand, model_name)
) ENGINE=InnoDB;

-- R4. Службовий автомобіль (17-21)
CREATE TABLE police_car (
    car_id        INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '17 ID_автомобіля (PK)',
    plate_number  VARCHAR(12)  NOT NULL COMMENT '18 Державний номер (AK)',
    model_id      INT UNSIGNED NOT NULL COMMENT '19 ID_моделі (FK -> R3)',
    year_made     SMALLINT UNSIGNED NOT NULL COMMENT '20 Рік випуску',
    unit_id       INT UNSIGNED NOT NULL COMMENT '21 ID_підрозділу закріплення (FK -> R2, рольове)',
    PRIMARY KEY (car_id),
    UNIQUE KEY uq_police_car_plate (plate_number),
    CONSTRAINT chk_police_car_year CHECK (year_made BETWEEN 1990 AND 2100),
    CONSTRAINT fk_police_car_model FOREIGN KEY (model_id) REFERENCES vehicle_model (model_id),
    CONSTRAINT fk_police_car_unit  FOREIGN KEY (unit_id)  REFERENCES unit (unit_id)
) ENGINE=InnoDB;

-- R5. Наряд (22-27)
CREATE TABLE shift (
    shift_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '22 ID_наряду (PK)',
    car_id      INT UNSIGNED NOT NULL COMMENT '23 ID_автомобіля (FK -> R4)',
    unit_id     INT UNSIGNED NOT NULL COMMENT '24 ID_підрозділу (FK -> R2)',
    call_sign   VARCHAR(20)  NOT NULL COMMENT '25 Позивний',
    start_dt    DATETIME     NOT NULL COMMENT '26 Початок',
    end_dt      DATETIME     NOT NULL COMMENT '27 Кінець',
    PRIMARY KEY (shift_id),
    CONSTRAINT chk_shift_time CHECK (end_dt > start_dt),              -- обмеження (д)
    CONSTRAINT fk_shift_car  FOREIGN KEY (car_id)  REFERENCES police_car (car_id),
    CONSTRAINT fk_shift_unit FOREIGN KEY (unit_id) REFERENCES unit (unit_id)
) ENGINE=InnoDB;

-- R6. Склад наряду (28-31)
CREATE TABLE shift_crew (
    crew_id     INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '28 ID_складу (PK)',
    shift_id    INT UNSIGNED NOT NULL COMMENT '29 ID_наряду (FK -> R5, AK)',
    officer_id  INT UNSIGNED NOT NULL COMMENT '30 ID_патрульного (FK -> R1, AK)',
    crew_role   ENUM('старший','молодший') NOT NULL COMMENT '31 Роль у наряді',
    PRIMARY KEY (crew_id),
    UNIQUE KEY uq_crew_shift_officer (shift_id, officer_id),
    CONSTRAINT fk_crew_shift   FOREIGN KEY (shift_id)   REFERENCES shift (shift_id),
    CONSTRAINT fk_crew_officer FOREIGN KEY (officer_id) REFERENCES patrol_officer (officer_id)
) ENGINE=InnoDB;

-- ===================== Реагування на події =====================

-- R7. Тип події (32-34)
CREATE TABLE event_type (
    type_id      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '32 ID_типу (PK)',
    type_name    VARCHAR(80)  NOT NULL COMMENT '33 Назва типу (AK)',
    description  VARCHAR(255) NULL     COMMENT '34 Опис типу',
    PRIMARY KEY (type_id),
    UNIQUE KEY uq_event_type_name (type_name)
) ENGINE=InnoDB;

-- R8. Виклик (35-40). call — зарезервоване слово, тому incident_call
CREATE TABLE incident_call (
    call_id           INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '35 ID_виклику (PK)',
    declared_type_id  INT UNSIGNED NOT NULL COMMENT '36 ID_типу заявлений (FK -> R7, рольове)',
    received_dt       DATETIME     NOT NULL COMMENT '37 Дата і час надходження',
    address           VARCHAR(150) NOT NULL COMMENT '38 Адреса виклику',
    description       VARCHAR(255) NULL     COMMENT '39 Опис виклику',
    caller_phone      VARCHAR(20)  NOT NULL COMMENT '40 Телефон заявника',
    PRIMARY KEY (call_id),
    CONSTRAINT fk_call_declared_type FOREIGN KEY (declared_type_id) REFERENCES event_type (type_id)
) ENGINE=InnoDB;

-- R9. Підстава реагування (41-43)
CREATE TABLE response_basis (
    basis_id           INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '41 ID_підстави (PK)',
    basis_name         VARCHAR(80)  NOT NULL COMMENT '42 Назва підстави (AK)',
    police_initiative  BOOLEAN      NOT NULL COMMENT '43 Ініціатива поліції (1 - так, 0 - ні)',
    PRIMARY KEY (basis_id),
    UNIQUE KEY uq_basis_name (basis_name)
) ENGINE=InnoDB;

-- R10. Подія (44-51). event — ключове слово MySQL, тому incident
CREATE TABLE incident (
    incident_id     INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '44 ID_події (PK)',
    shift_id        INT UNSIGNED NOT NULL COMMENT '45 ID_наряду (FK -> R5)',
    basis_id        INT UNSIGNED NOT NULL COMMENT '46 ID_підстави (FK -> R9)',
    call_id         INT UNSIGNED NULL     COMMENT '47 ID_виклику (FK -> R8), NULL для ініціативи поліції',
    actual_type_id  INT UNSIGNED NOT NULL COMMENT '48 ID_типу фактичний (FK -> R7)',
    event_dt        DATETIME     NOT NULL COMMENT '49 Дата і час події',
    place           VARCHAR(150) NOT NULL COMMENT '50 Місце події',
    result_text     VARCHAR(255) NULL     COMMENT '51 Опис і результат',
    PRIMARY KEY (incident_id),
    CONSTRAINT fk_incident_shift FOREIGN KEY (shift_id)       REFERENCES shift (shift_id),
    CONSTRAINT fk_incident_basis FOREIGN KEY (basis_id)       REFERENCES response_basis (basis_id),
    CONSTRAINT fk_incident_call  FOREIGN KEY (call_id)        REFERENCES incident_call (call_id),
    CONSTRAINT fk_incident_type  FOREIGN KEY (actual_type_id) REFERENCES event_type (type_id)
) ENGINE=InnoDB;

-- ===================== Учасники подій =====================

-- R11. Особа (52-59). Серія документа може бути NULL (ID-картка)
CREATE TABLE person (
    person_id       INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '52 ID_особи (PK)',
    full_name       VARCHAR(100) NOT NULL COMMENT '53 ПІБ',
    birth_date      DATE         NOT NULL COMMENT '54 Дата народження',
    address         VARCHAR(150) NULL     COMMENT '55 Адреса проживання',
    doc_type        ENUM('паспорт','ID-картка','закордонний паспорт') NOT NULL COMMENT '56 Тип документа (AK)',
    doc_series      VARCHAR(5)   NULL     COMMENT '57 Серія документа (AK)',
    doc_number      VARCHAR(9)   NOT NULL COMMENT '58 Номер документа (AK)',
    driver_license  VARCHAR(12)  NULL     COMMENT '59 Номер посвідчення водія (NULL, якщо немає)',
    PRIMARY KEY (person_id),
    UNIQUE KEY uq_person_doc (doc_type, doc_series, doc_number)
) ENGINE=InnoDB;

-- R12. Транспортний засіб учасника (60-64)
CREATE TABLE vehicle (
    vehicle_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '60 ID_ТЗ (PK)',
    plate_number  VARCHAR(12)  NOT NULL COMMENT '61 Державний номер ТЗ (AK)',
    model_id      INT UNSIGNED NOT NULL COMMENT '62 ID_моделі (FK -> R3, рольове)',
    year_made     SMALLINT UNSIGNED NOT NULL COMMENT '63 Рік випуску ТЗ',
    color         VARCHAR(30)  NOT NULL COMMENT '64 Колір',
    PRIMARY KEY (vehicle_id),
    UNIQUE KEY uq_vehicle_plate (plate_number),
    CONSTRAINT chk_vehicle_year CHECK (year_made BETWEEN 1950 AND 2100),
    CONSTRAINT fk_vehicle_model FOREIGN KEY (model_id) REFERENCES vehicle_model (model_id)
) ENGINE=InnoDB;

-- R13. Учасник події (65-70): зв'язок N:M "подія - особа" з роллю
CREATE TABLE participant (
    participant_id    INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '65 ID_учасника (PK)',
    incident_id       INT UNSIGNED NOT NULL COMMENT '66 ID_події (FK -> R10, AK)',
    person_id         INT UNSIGNED NOT NULL COMMENT '67 ID_особи (FK -> R11, AK)',
    vehicle_id        INT UNSIGNED NULL     COMMENT '68 ID_ТЗ (FK -> R12), NULL для пішохода/свідка',
    participant_role  ENUM('водій','пасажир','пішохід','велосипедист','потерпілий','свідок','порушник')
                      NOT NULL COMMENT '69 Роль у події',
    explanation       VARCHAR(255) NULL     COMMENT '70 Пояснення',
    PRIMARY KEY (participant_id),
    UNIQUE KEY uq_participant (incident_id, person_id),             -- обмеження (д)
    CONSTRAINT fk_participant_incident FOREIGN KEY (incident_id) REFERENCES incident (incident_id),
    CONSTRAINT fk_participant_person   FOREIGN KEY (person_id)   REFERENCES person (person_id),
    CONSTRAINT fk_participant_vehicle  FOREIGN KEY (vehicle_id)  REFERENCES vehicle (vehicle_id)
) ENGINE=InnoDB;

-- ===================== Правопорушення і стягнення =====================

-- R14. Стаття (71-76): ключ — трійка (кодекс, номер, частина).
-- Для статей без частин частина = '—'.
CREATE TABLE article (
    article_id      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '71 ID_статті (PK)',
    code            ENUM('КУпАП','ККУ') NOT NULL COMMENT '72 Кодекс (AK)',
    article_number  VARCHAR(10)  NOT NULL COMMENT '73 Номер статті (AK)',
    part            VARCHAR(5)   NOT NULL COMMENT '74 Частина (AK)',
    article_title   VARCHAR(200) NOT NULL COMMENT '75 Назва статті',
    jurisdiction    ENUM('поліція','суд') NOT NULL COMMENT '76 Підвідомчість',
    PRIMARY KEY (article_id),
    UNIQUE KEY uq_article (code, article_number, part)
) ENGINE=InnoDB;

-- R15. Вид стягнення (77-79)
CREATE TABLE penalty_type (
    penalty_type_id  INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '77 ID_виду (PK)',
    penalty_name     VARCHAR(60)  NOT NULL COMMENT '78 Назва виду (AK)',
    size_unit        VARCHAR(20)  NOT NULL COMMENT '79 Одиниця розміру',
    PRIMARY KEY (penalty_type_id),
    UNIQUE KEY uq_penalty_name (penalty_name)
) ENGINE=InnoDB;

-- R16. Санкція статті (80-85)
CREATE TABLE sanction (
    sanction_id      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '80 ID_санкції (PK)',
    article_id       INT UNSIGNED NOT NULL COMMENT '81 ID_статті (FK -> R14, AK)',
    penalty_type_id  INT UNSIGNED NOT NULL COMMENT '82 ID_виду (FK -> R15, AK)',
    min_size         DECIMAL(10,2) NOT NULL COMMENT '83 Мінімальний розмір',
    max_size         DECIMAL(10,2) NOT NULL COMMENT '84 Максимальний розмір',
    sanction_kind    ENUM('основне','додаткове') NOT NULL COMMENT '85 Основне/додаткове',
    PRIMARY KEY (sanction_id),
    UNIQUE KEY uq_sanction (article_id, penalty_type_id),
    CONSTRAINT chk_sanction_size CHECK (min_size >= 0 AND min_size <= max_size),
    CONSTRAINT fk_sanction_article FOREIGN KEY (article_id)      REFERENCES article (article_id),
    CONSTRAINT fk_sanction_type    FOREIGN KEY (penalty_type_id) REFERENCES penalty_type (penalty_type_id)
) ENGINE=InnoDB;

-- R17. Протокол / постанова (86-93): один документ на одного учасника за однією статтею
CREATE TABLE legal_document (
    doc_id          INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '86 ID_документа (PK)',
    doc_kind        ENUM('протокол','постанова') NOT NULL COMMENT '87 Вид документа',
    form_number     VARCHAR(16)  NOT NULL COMMENT '88 Серія і номер бланка (AK)',
    participant_id  INT UNSIGNED NOT NULL COMMENT '89 ID_учасника (FK -> R13)',
    officer_id      INT UNSIGNED NOT NULL COMMENT '90 ID_патрульного, що склав (FK -> R1)',
    article_id      INT UNSIGNED NOT NULL COMMENT '91 ID_статті (FK -> R14)',
    drawn_dt        DATETIME     NOT NULL COMMENT '92 Дата і час складання',
    review_status   ENUM('складено','на розгляді','розглянуто','оскаржено')
                    NOT NULL DEFAULT 'складено' COMMENT '93 Статус розгляду',
    PRIMARY KEY (doc_id),
    UNIQUE KEY uq_document_form (form_number),
    CONSTRAINT fk_document_participant FOREIGN KEY (participant_id) REFERENCES participant (participant_id),
    CONSTRAINT fk_document_officer     FOREIGN KEY (officer_id)     REFERENCES patrol_officer (officer_id),
    CONSTRAINT fk_document_article     FOREIGN KEY (article_id)     REFERENCES article (article_id)
) ENGINE=InnoDB;

-- R18. Призначене стягнення (94-100)
CREATE TABLE imposed_penalty (
    imposed_id        INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '94 ID_призначення (PK)',
    doc_id            INT UNSIGNED NOT NULL COMMENT '95 ID_документа (FK -> R17, AK)',
    penalty_type_id   INT UNSIGNED NOT NULL COMMENT '96 ID_виду (FK -> R15, AK)',
    penalty_size      DECIMAL(10,2) NULL    COMMENT '97 Розмір (NULL для зауваження/попередження)',
    imposed_by        ENUM('поліція','суд') NOT NULL COMMENT '98 Ким призначено',
    decision_date     DATE         NOT NULL COMMENT '99 Дата рішення',
    execution_status  ENUM('очікує виконання','виконано','не виконано') NOT NULL COMMENT '100 Стан виконання',
    PRIMARY KEY (imposed_id),
    UNIQUE KEY uq_imposed (doc_id, penalty_type_id),
    CONSTRAINT chk_imposed_size CHECK (penalty_size IS NULL OR penalty_size >= 0),
    CONSTRAINT fk_imposed_doc  FOREIGN KEY (doc_id)          REFERENCES legal_document (doc_id),
    CONSTRAINT fk_imposed_type FOREIGN KEY (penalty_type_id) REFERENCES penalty_type (penalty_type_id)
) ENGINE=InnoDB;

-- Перевірка результату
SHOW TABLES;
DESCRIBE unit;
DESCRIBE patrol_officer;
DESCRIBE vehicle_model;
DESCRIBE police_car;
DESCRIBE shift;
DESCRIBE shift_crew;
DESCRIBE event_type;
DESCRIBE incident_call;
DESCRIBE response_basis;
DESCRIBE incident;
DESCRIBE person;
DESCRIBE vehicle;
DESCRIBE participant;
DESCRIBE article;
DESCRIBE penalty_type;
DESCRIBE sanction;
DESCRIBE legal_document;
DESCRIBE imposed_penalty;
