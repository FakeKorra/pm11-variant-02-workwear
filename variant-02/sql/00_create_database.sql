-- Шаг 1. Создание собственной БД варианта 02 «Магазин рабочей одежды»
CREATE DATABASE IF NOT EXISTS pm11_v02
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_bin;

USE pm11_v02;

-- Проверка среды и БД (скриншот для рисунка 2)
SELECT VERSION() AS server_version,
       DATABASE() AS current_db,
       @@character_set_database AS charset,
       @@collation_database AS collation;

