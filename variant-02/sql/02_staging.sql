-- Шаг 3. Промежуточный слой и журнал отклонений
-- Выполнять один раз, после 01_schema.sql
USE pm11_v02;

-- Пять stg_таблиц повторяют поля CSV как TEXT до проверки.
-- source_row = номер записи с учётом заголовка (первая запись данных = 2).
-- При импорте CSV в DataGrip заполняются только поля CSV, остальное считается само.

CREATE TABLE stg_products (
    stg_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    source_file VARCHAR(50) NOT NULL DEFAULT 'products.csv',
    source_row  INT UNSIGNED AS (stg_id + 1) VIRTUAL,
    category     TEXT,
    subcategory  TEXT,
    image_path   TEXT,
    name         TEXT,
    manufacturer TEXT,
    description  TEXT,
    composition  TEXT,
    price        TEXT,
    PRIMARY KEY (stg_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stg_sizes (
    stg_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    source_file VARCHAR(50) NOT NULL DEFAULT 'sizes.csv',
    source_row  INT UNSIGNED AS (stg_id + 1) VIRTUAL,
    label TEXT,
    PRIMARY KEY (stg_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stg_stock (
    stg_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    source_file VARCHAR(50) NOT NULL DEFAULT 'stock.csv',
    source_row  INT UNSIGNED AS (stg_id + 1) VIRTUAL,
    name         TEXT,
    manufacturer TEXT,
    size         TEXT,
    available    TEXT,
    PRIMARY KEY (stg_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stg_users (
    stg_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    source_file VARCHAR(50) NOT NULL DEFAULT 'users.csv',
    source_row  INT UNSIGNED AS (stg_id + 1) VIRTUAL,
    last_name  TEXT,
    first_name TEXT,
    patronymic TEXT,
    login      TEXT,
    role       TEXT,
    PRIMARY KEY (stg_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stg_orders (
    stg_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    source_file VARCHAR(50) NOT NULL DEFAULT 'orders.csv',
    source_row  INT UNSIGNED AS (stg_id + 1) VIRTUAL,
    order_id     TEXT,
    ordered_at   TEXT,
    full_name    TEXT,
    category     TEXT,
    name         TEXT,
    manufacturer TEXT,
    size         TEXT,
    quantity     TEXT,
    unit_price   TEXT,
    PRIMARY KEY (stg_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- Журнал: координата записи, причина, решение, старое и новое значение
CREATE TABLE import_issue (
    issue_id    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    source_file VARCHAR(50)  NOT NULL,
    source_row  INT UNSIGNED NOT NULL,
    issue_code  VARCHAR(50)  NOT NULL,
    reason      VARCHAR(255) NOT NULL,
    disposition VARCHAR(50)  NOT NULL,
    old_value   TEXT,
    new_value   TEXT,
    PRIMARY KEY (issue_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

SHOW TABLES;
