-- Учебная копия для показа отказа импорта. Рабочая база pm11_v02 не меняется.
-- Создаёт базу pm11_v02_demo: те же таблицы, чистые данные из stg и процедуру import_checked.
DROP DATABASE IF EXISTS pm11_v02_demo;
CREATE DATABASE pm11_v02_demo CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
USE pm11_v02_demo;

CREATE TABLE category LIKE pm11_v02.category;
CREATE TABLE subcategory LIKE pm11_v02.subcategory;
CREATE TABLE manufacturer LIKE pm11_v02.manufacturer;
CREATE TABLE size LIKE pm11_v02.size;
CREATE TABLE product LIKE pm11_v02.product;
CREATE TABLE stock_item LIKE pm11_v02.stock_item;
CREATE TABLE app_role LIKE pm11_v02.app_role;
CREATE TABLE customer LIKE pm11_v02.customer;
CREATE TABLE sales_order LIKE pm11_v02.sales_order;
CREATE TABLE order_line LIKE pm11_v02.order_line;
CREATE TABLE stg_products LIKE pm11_v02.stg_products;
CREATE TABLE stg_sizes LIKE pm11_v02.stg_sizes;
CREATE TABLE stg_stock LIKE pm11_v02.stg_stock;
CREATE TABLE stg_users LIKE pm11_v02.stg_users;
CREATE TABLE stg_orders LIKE pm11_v02.stg_orders;
CREATE TABLE import_issue LIKE pm11_v02.import_issue;

INSERT INTO stg_products (category, subcategory, image_path, name, manufacturer, description, composition, price)
SELECT category, subcategory, image_path, name, manufacturer, description, composition, price FROM pm11_v02.stg_products ORDER BY stg_id;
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
