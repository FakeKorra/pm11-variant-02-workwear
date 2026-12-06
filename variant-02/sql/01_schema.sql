-- Шаг 2. Схема БД pm11_v02 «Магазин рабочей одежды»
-- Выполнять один раз, после 00_create_database.sql
USE pm11_v02;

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
