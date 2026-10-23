-- =====================================================================
-- Лабораторна №3, варіант 7. Скрипт 5: демонстрація роботи тригерів.
-- Запускати з ключем --force: команди, які тригер має відхилити, завершуються
-- помилкою 1644 (SQLSTATE 45000), решта виконується далі.
-- =====================================================================
SET NAMES utf8mb4;
USE patrol_police_lab3;

-- ---- Тригер 1: заборона вилучення актуального документа ----------------
-- Стан до перевірки
SELECT doc_id, form_number, is_actual FROM legal_document WHERE doc_id IN (2, 3);

-- Спроба вилучити АКТУАЛЬНИЙ документ -> ERROR 1644
DELETE FROM legal_document WHERE doc_id = 2;
SELECT doc_id, form_number, is_actual FROM legal_document WHERE doc_id = 2;

-- Вилучення НЕАКТУАЛЬНОГО (тестового) документа дозволено
INSERT INTO legal_document (doc_kind, form_number, participant_id, officer_id, article_id, drawn_dt, review_status)
VALUES ('протокол', 'ТЕСТ-000001', 3, 1, 5, '2026-09-21 12:00:00', 'складено');
SELECT doc_id, form_number, is_actual FROM legal_document WHERE form_number = 'ТЕСТ-000001';
-- поки він актуальний (is_actual = 1) вилучити не вийде:
DELETE FROM legal_document WHERE form_number = 'ТЕСТ-000001';
-- переводимо в неактуальний і вилучаємо
UPDATE legal_document SET is_actual = 0 WHERE form_number = 'ТЕСТ-000001';
DELETE FROM legal_document WHERE form_number = 'ТЕСТ-000001';
SELECT doc_id, form_number FROM legal_document WHERE form_number = 'ТЕСТ-000001';

-- ---- Тригер 2: подія в межах часу наряду ------------------------------
-- Наряд №1: 2026-09-20 08:00-20:00. Подія о 23:00 того ж дня -> ERROR 1644
INSERT INTO incident (shift_id, basis_id, call_id, actual_type_id, event_dt, place, result_text)
VALUES (1, 4, NULL, 2, '2026-09-20 23:00:00', 'м. Львів, вул. Тестова, 1', 'Подія поза часом наряду');

-- Подія о 12:00 у тому самому наряді проходить
INSERT INTO incident (shift_id, basis_id, call_id, actual_type_id, event_dt, place, result_text)
VALUES (1, 4, NULL, 2, '2026-09-20 12:00:00', 'м. Львів, вул. Тестова, 1', 'Тестова подія');
SELECT incident_id, shift_id, event_dt, place FROM incident WHERE place LIKE '%Тестова%';
-- прибираємо тестову подію
DELETE FROM incident WHERE place LIKE '%Тестова%';

-- ---- Тригер 3: статус не можна «перестрибнути» ------------------------
-- Документ 9 (ААД-000106) має статус «складено» (номер 1). Спроба одразу «розглянуто»
-- (номер 3) -> тригер залишає старе значення: Rows matched 1, Changed 0
SELECT doc_id, form_number, review_status FROM legal_document WHERE doc_id = 9;
UPDATE legal_document SET review_status = 'розглянуто' WHERE doc_id = 9;
SELECT doc_id, form_number, review_status FROM legal_document WHERE doc_id = 9;
-- Крок на один етап («на розгляді») дозволено
UPDATE legal_document SET review_status = 'на розгляді' WHERE doc_id = 9;
SELECT doc_id, form_number, review_status FROM legal_document WHERE doc_id = 9;
-- Повертаємо початковий стан
UPDATE legal_document SET review_status = 'складено' WHERE doc_id = 9;
SELECT doc_id, form_number, review_status FROM legal_document WHERE doc_id = 9;
