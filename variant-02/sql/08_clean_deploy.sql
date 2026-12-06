-- Чистое развёртывание: новая база pm11_v02_clean строится с нуля из файлов проекта.
-- Выполнить целиком: Ctrl+A, затем Ctrl+Enter. Рабочая база pm11_v02 не меняется.
-- Содержимое CSV берётся из уже загруженных stg-таблиц pm11_v02 (повторная загрузка файлов не делается).
DROP DATABASE IF EXISTS pm11_v02_clean;
CREATE DATABASE pm11_v02_clean CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
USE pm11_v02_clean;

-- Шаг 2. Схема БД pm11_v02 «Магазин рабочей одежды»
-- Выполнять один раз, после 00_create_database.sql


CREATE TABLE category (
    category_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name        VARCHAR(100) NOT NULL,
    PRIMARY KEY (category_id),
    UNIQUE KEY uq_category_name (name),
    CONSTRAINT ck_category_name CHECK (CHAR_LENGTH(TRIM(name)) > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE subcategory (
    subcategory_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    category_id    INT UNSIGNED NOT NULL,
    name           VARCHAR(100) NOT NULL,
    PRIMARY KEY (subcategory_id),
    UNIQUE KEY uq_subcategory (category_id, name),
    CONSTRAINT fk_subcategory_category FOREIGN KEY (category_id)
        REFERENCES category (category_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE manufacturer (
    manufacturer_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name            VARCHAR(150) NOT NULL,
    PRIMARY KEY (manufacturer_id),
    UNIQUE KEY uq_manufacturer_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE size (
    size_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    label   VARCHAR(20) NOT NULL,
    PRIMARY KEY (size_id),
    UNIQUE KEY uq_size_label (label)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE product (
    product_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    subcategory_id  INT UNSIGNED NOT NULL,
    manufacturer_id INT UNSIGNED NOT NULL,
    name            VARCHAR(200) NOT NULL,
    image_path      VARCHAR(255) NOT NULL DEFAULT '',
    description     TEXT NOT NULL,
    composition     VARCHAR(255) NOT NULL,
    price           DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (product_id),
    UNIQUE KEY uq_product (name, manufacturer_id),
    CONSTRAINT ck_product_price CHECK (price > 0),
    CONSTRAINT fk_product_subcategory FOREIGN KEY (subcategory_id)
        REFERENCES subcategory (subcategory_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_product_manufacturer FOREIGN KEY (manufacturer_id)
        REFERENCES manufacturer (manufacturer_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stock_item (
    item_id    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    product_id INT UNSIGNED NOT NULL,
    size_id    INT UNSIGNED NOT NULL,
    available  INT NOT NULL,
    PRIMARY KEY (item_id),
    UNIQUE KEY uq_stock_item (product_id, size_id),
    CONSTRAINT ck_stock_available CHECK (available >= 0),
    CONSTRAINT fk_stock_product FOREIGN KEY (product_id)
        REFERENCES product (product_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_stock_size FOREIGN KEY (size_id)
        REFERENCES size (size_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE app_role (
    role_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name    VARCHAR(50) NOT NULL,
    PRIMARY KEY (role_id),
    UNIQUE KEY uq_role_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE customer (
    customer_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    login       VARCHAR(50) NOT NULL,
    last_name   VARCHAR(100) NOT NULL,
    first_name  VARCHAR(100) NOT NULL,
    patronymic  VARCHAR(100) NOT NULL DEFAULT '',
    role_id     INT UNSIGNED NOT NULL,
    PRIMARY KEY (customer_id),
    UNIQUE KEY uq_customer_login (login),
    CONSTRAINT fk_customer_role FOREIGN KEY (role_id)
        REFERENCES app_role (role_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE sales_order (
    order_id    INT UNSIGNED NOT NULL,
    customer_id INT UNSIGNED NOT NULL,
    ordered_at  DATETIME NOT NULL,
    PRIMARY KEY (order_id),
    CONSTRAINT fk_order_customer FOREIGN KEY (customer_id)
        REFERENCES customer (customer_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE order_line (
    order_id   INT UNSIGNED NOT NULL,
    item_id    INT UNSIGNED NOT NULL,
    quantity   INT NOT NULL,
    unit_price DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (order_id, item_id),
    CONSTRAINT ck_line_quantity CHECK (quantity > 0),
    CONSTRAINT ck_line_price CHECK (unit_price > 0),
    CONSTRAINT fk_line_order FOREIGN KEY (order_id)
        REFERENCES sales_order (order_id) ON DELETE CASCADE ON UPDATE RESTRICT,
    CONSTRAINT fk_line_item FOREIGN KEY (item_id)
        REFERENCES stock_item (item_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- Проверка: список созданных таблиц (скриншот для следующих рисунков)
SHOW TABLES;
-- Шаг 3. Промежуточный слой и журнал отклонений
-- Выполнять один раз, после 01_schema.sql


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



INSERT INTO stg_products (category, subcategory, image_path, name, manufacturer, description, composition, price) SELECT category, subcategory, image_path, name, manufacturer, description, composition, price FROM pm11_v02.stg_products ORDER BY stg_id;
INSERT INTO stg_sizes (label) SELECT label FROM pm11_v02.stg_sizes ORDER BY stg_id;
INSERT INTO stg_stock (name, manufacturer, size, available) SELECT name, manufacturer, size, available FROM pm11_v02.stg_stock ORDER BY stg_id;
INSERT INTO stg_users (last_name, first_name, patronymic, login, role) SELECT last_name, first_name, patronymic, login, role FROM pm11_v02.stg_users ORDER BY stg_id;
INSERT INTO stg_orders (order_id, ordered_at, full_name, category, name, manufacturer, size, quantity, unit_price) SELECT order_id, ordered_at, full_name, category, name, manufacturer, size, quantity, unit_price FROM pm11_v02.stg_orders ORDER BY stg_id;

DROP PROCEDURE IF EXISTS import_checked;

CREATE PROCEDURE import_checked()
BEGIN
    DECLARE issues INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Защита от повторного переноса
    IF (SELECT COUNT(*) FROM product) > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Импорт уже выполнен: основные таблицы не пусты';
    END IF;

    -- Журнал import_issue сохраняется: процедура не удаляет старые записи.
    -- При повторных проверках новые замечания добавляются в журнал.

    -- ===== products.csv =====
    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'products.csv', source_row, 'PRODUCT_NAME_EMPTY', 'Пустое название модели', 'rejected', name, NULL
    FROM stg_products WHERE name IS NULL OR TRIM(name) = '';

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'products.csv', source_row, 'PRICE_INVALID', 'Цена не является положительным числом', 'rejected', price, NULL
    FROM stg_products
    WHERE COALESCE(price REGEXP '^[0-9]+([.][0-9]+)?$', 0) = 0 OR price + 0 <= 0;

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'products.csv', a.source_row, 'PRODUCT_DUPLICATE', 'Повтор пары модель + производитель', 'rejected', a.name, NULL
    FROM stg_products a
    JOIN stg_products b ON b.name = a.name AND b.manufacturer = a.manufacturer AND b.stg_id < a.stg_id;

    -- ===== sizes.csv =====
    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'sizes.csv', source_row, 'SIZE_EMPTY', 'Пустая маркировка', 'rejected', label, NULL
    FROM stg_sizes WHERE label IS NULL OR TRIM(label) = '';

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'sizes.csv', a.source_row, 'SIZE_DUPLICATE', 'Повтор маркировки', 'rejected', a.label, NULL
    FROM stg_sizes a
    JOIN stg_sizes b ON b.label = a.label AND b.stg_id < a.stg_id;

    -- ===== users.csv =====
    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'users.csv', source_row, 'LOGIN_EMPTY', 'Пустой логин', 'rejected', login, NULL
    FROM stg_users WHERE login IS NULL OR TRIM(login) = '';

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'users.csv', a.source_row, 'LOGIN_DUPLICATE', 'Повтор логина', 'rejected', a.login, NULL
    FROM stg_users a
    JOIN stg_users b ON b.login = a.login AND b.stg_id < a.stg_id;

    -- ===== stock.csv =====
    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'stock.csv', s.source_row, 'STOCK_PRODUCT_NOT_FOUND', 'Модель не найдена в products.csv', 'rejected',
           CONCAT(s.name, ' / ', s.manufacturer), NULL
    FROM stg_stock s
    LEFT JOIN stg_products p ON p.name = s.name AND p.manufacturer = s.manufacturer
    WHERE p.stg_id IS NULL;

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'stock.csv', s.source_row, 'STOCK_SIZE_NOT_FOUND', 'Маркировка не найдена в sizes.csv', 'rejected', s.size, NULL
    FROM stg_stock s
    LEFT JOIN stg_sizes z ON z.label = s.size
    WHERE z.stg_id IS NULL;

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'stock.csv', source_row, 'AVAILABLE_INVALID', 'Остаток не является целым числом не меньше 0', 'rejected', available, NULL
    FROM stg_stock
    WHERE COALESCE(available REGEXP '^[0-9]+$', 0) = 0;

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'stock.csv', a.source_row, 'STOCK_DUPLICATE', 'Повтор пары модель + маркировка', 'rejected',
           CONCAT(a.name, ' / ', a.size), NULL
    FROM stg_stock a
    JOIN stg_stock b ON b.name = a.name AND b.manufacturer = a.manufacturer AND b.size = a.size AND b.stg_id < a.stg_id;

    -- ===== orders.csv =====
    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'orders.csv', o.source_row, 'ORDER_CUSTOMER_NOT_FOUND', 'ФИО не определяет ровно одного клиента', 'rejected', o.full_name, NULL
    FROM stg_orders o
    WHERE (SELECT COUNT(*) FROM stg_users u
           WHERE CONCAT_WS(' ', u.last_name, u.first_name, NULLIF(u.patronymic, '')) = o.full_name) <> 1;

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'orders.csv', o.source_row, 'ORDER_ITEM_NOT_FOUND', 'Нет размерной позиции (модель + производитель + маркировка) в stock.csv', 'rejected',
           CONCAT(o.name, ' / ', o.manufacturer, ' / ', o.size), NULL
    FROM stg_orders o
    LEFT JOIN stg_stock s ON s.name = o.name AND s.manufacturer = o.manufacturer AND s.size = o.size
    WHERE s.stg_id IS NULL;

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'orders.csv', source_row, 'QUANTITY_INVALID', 'Количество не является целым числом больше 0', 'rejected', quantity, NULL
    FROM stg_orders
    WHERE COALESCE(quantity REGEXP '^[1-9][0-9]*$', 0) = 0;

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'orders.csv', source_row, 'UNIT_PRICE_INVALID', 'Цена покупки не является положительным числом', 'rejected', unit_price, NULL
    FROM stg_orders
    WHERE COALESCE(unit_price REGEXP '^[0-9]+([.][0-9]+)?$', 0) = 0 OR unit_price + 0 <= 0;

    INSERT INTO import_issue (source_file, source_row, issue_code, reason, disposition, old_value, new_value)
    SELECT 'orders.csv', source_row, 'ORDER_DATE_INVALID', 'Дата заказа не распознана', 'rejected', ordered_at, NULL
    FROM stg_orders
    WHERE STR_TO_DATE(ordered_at, '%Y-%m-%d %H:%i:%s') IS NULL;

    SELECT COUNT(*) INTO issues FROM import_issue;

    IF issues > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Импорт отклонён: причины записаны в таблицу import_issue';
    END IF;

    -- ===== Перенос в основные таблицы =====
    START TRANSACTION;

    INSERT INTO category (name)
    SELECT DISTINCT category FROM stg_products ORDER BY category;

    INSERT INTO subcategory (category_id, name)
    SELECT DISTINCT c.category_id, p.subcategory
    FROM stg_products p JOIN category c ON c.name = p.category
    ORDER BY c.category_id, p.subcategory;

    INSERT INTO manufacturer (name)
    SELECT DISTINCT manufacturer FROM stg_products ORDER BY manufacturer;

    INSERT INTO size (label)
    SELECT label FROM stg_sizes ORDER BY stg_id;

    INSERT INTO product (subcategory_id, manufacturer_id, name, image_path, description, composition, price)
    SELECT sc.subcategory_id, m.manufacturer_id, p.name, COALESCE(p.image_path, ''),
           COALESCE(p.description, ''), COALESCE(p.composition, ''), CAST(p.price AS DECIMAL(12,2))
    FROM stg_products p
    JOIN category c ON c.name = p.category
    JOIN subcategory sc ON sc.category_id = c.category_id AND sc.name = p.subcategory
    JOIN manufacturer m ON m.name = p.manufacturer
    ORDER BY p.stg_id;

    INSERT INTO stock_item (product_id, size_id, available)
    SELECT pr.product_id, z.size_id, CAST(s.available AS SIGNED)
    FROM stg_stock s
    JOIN manufacturer m ON m.name = s.manufacturer
    JOIN product pr ON pr.name = s.name AND pr.manufacturer_id = m.manufacturer_id
    JOIN size z ON z.label = s.size
    ORDER BY s.stg_id;

    INSERT INTO app_role (name)
    SELECT DISTINCT role FROM stg_users ORDER BY role;

    INSERT INTO customer (login, last_name, first_name, patronymic, role_id)
    SELECT u.login, u.last_name, u.first_name, COALESCE(u.patronymic, ''), r.role_id
    FROM stg_users u JOIN app_role r ON r.name = u.role
    ORDER BY u.stg_id;

    INSERT INTO sales_order (order_id, customer_id, ordered_at)
    SELECT CAST(o.order_id AS UNSIGNED),
           MIN(c.customer_id),
           MIN(STR_TO_DATE(o.ordered_at, '%Y-%m-%d %H:%i:%s'))
    FROM stg_orders o
    JOIN customer c ON CONCAT_WS(' ', c.last_name, c.first_name, NULLIF(c.patronymic, '')) = o.full_name
    GROUP BY CAST(o.order_id AS UNSIGNED)
    ORDER BY CAST(o.order_id AS UNSIGNED);

    INSERT INTO order_line (order_id, item_id, quantity, unit_price)
    SELECT CAST(o.order_id AS UNSIGNED), si.item_id, CAST(o.quantity AS SIGNED), CAST(o.unit_price AS DECIMAL(12,2))
    FROM stg_orders o
    JOIN manufacturer m ON m.name = o.manufacturer
    JOIN product pr ON pr.name = o.name AND pr.manufacturer_id = m.manufacturer_id
    JOIN size z ON z.label = o.size
    JOIN stock_item si ON si.product_id = pr.product_id AND si.size_id = z.size_id
    ORDER BY o.stg_id;

    COMMIT;
END;


CALL import_checked();

SELECT 'product' AS object, COUNT(*) AS n FROM product
UNION ALL SELECT 'size', COUNT(*) FROM size
UNION ALL SELECT 'stock_item', COUNT(*) FROM stock_item
UNION ALL SELECT 'customer', COUNT(*) FROM customer
UNION ALL SELECT 'sales_order', COUNT(*) FROM sales_order
UNION ALL SELECT 'order_line', COUNT(*) FROM order_line
UNION ALL SELECT 'sum_available', SUM(available) FROM stock_item
UNION ALL SELECT 'history_sum', SUM(quantity * unit_price) FROM order_line
UNION ALL SELECT 'import_issue', COUNT(*) FROM import_issue;
