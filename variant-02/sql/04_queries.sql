-- Контрольные запросы варианта 02 «Магазин рабочей одежды»
-- Файл только читает данные, изменения в таблицы не вносит.
USE pm11_v02;

-- 1. Контроль количества объектов и сумм относительно context.json
SELECT 'product' AS object_name, COUNT(*) AS actual_value FROM product
UNION ALL SELECT 'size', COUNT(*) FROM size
UNION ALL SELECT 'stock_item', COUNT(*) FROM stock_item
UNION ALL SELECT 'customer', COUNT(*) FROM customer
UNION ALL SELECT 'sales_order', COUNT(*) FROM sales_order
UNION ALL SELECT 'order_line', COUNT(*) FROM order_line
UNION ALL SELECT 'available_total', COALESCE(SUM(available), 0) FROM stock_item
UNION ALL SELECT 'historical_total', COALESCE(SUM(quantity * unit_price), 0) FROM order_line
UNION ALL SELECT 'issue_count', COUNT(*) FROM import_issue;

-- 2. Позиции магазина с категорией, моделью, производителем, размером и остатком
SELECT c.name AS category,
       sc.name AS subcategory,
       p.name AS product,
       m.name AS manufacturer,
       z.label AS size,
       si.available
FROM stock_item si
JOIN product p ON p.product_id = si.product_id
JOIN subcategory sc ON sc.subcategory_id = p.subcategory_id
JOIN category c ON c.category_id = sc.category_id
JOIN manufacturer m ON m.manufacturer_id = p.manufacturer_id
JOIN size z ON z.size_id = si.size_id
ORDER BY p.product_id, z.size_id;

-- 3. Заказ: покупатель, дата, позиции, цена покупки и сумма строки
SELECT so.order_id,
       so.ordered_at,
       CONCAT_WS(' ', cu.last_name, cu.first_name, NULLIF(cu.patronymic, '')) AS customer,
       p.name AS product,
       z.label AS size,
       ol.quantity,
       ol.unit_price,
       ol.quantity * ol.unit_price AS line_total,
       p.price AS current_product_price
FROM sales_order so
JOIN customer cu ON cu.customer_id = so.customer_id
JOIN order_line ol ON ol.order_id = so.order_id
JOIN stock_item si ON si.item_id = ol.item_id
JOIN product p ON p.product_id = si.product_id
JOIN size z ON z.size_id = si.size_id
ORDER BY so.order_id, p.product_id;

-- 4. Содержимое журнала отклонений
SELECT source_file, source_row, issue_code, reason, disposition, old_value, new_value
FROM import_issue
ORDER BY issue_id;

-- 5. Ограничения основных таблиц, отражённые в схеме
SHOW CREATE TABLE product;
SHOW CREATE TABLE stock_item;
SHOW CREATE TABLE order_line;
