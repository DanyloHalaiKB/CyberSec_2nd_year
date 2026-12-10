-- =====================================================================
-- Запуск усіх скриптів курсової роботи за один вхід у MySQL.
-- Відкрий консоль у теці sql (cd ...\Курсова\sql), увійди:
--     mysql -u root -p --default-character-set=utf8mb4
-- і виконай:
--     SOURCE 00_run_all.sql
-- Шляхи відносні до поточної теки консолі.
-- =====================================================================
SOURCE 01_create_schema.sql
SOURCE 02_views_routines_triggers.sql
SOURCE 03_insert_data.sql
SOURCE 04_select_queries.sql
SOURCE 05_users_privileges.sql
SOURCE 06_dml_integrity_demo.sql
