-- Проверка ограничений варианта 02.
-- Выполнять ПО ОДНОМУ запросу: каждый INSERT/UPDATE ниже должен завершиться ошибкой.
-- Ограничения не позволяют изменить корректные данные.
USE pm11_v02;

-- Тест 1. Дублирование пары модель + размер в stock_item (ожидается duplicate key)
INSERT INTO stock_item (product_id, size_id, available)
SELECT product_id, size_id, available
FROM stock_item
ORDER BY item_id
LIMIT 1;

-- Тест 2. Отрицательный остаток (ожидается нарушение ck_stock_available)
UPDATE stock_item
SET available = -1
WHERE item_id = 1;

-- Тест 3. Ссылка на отсутствующую размерную позицию (ожидается foreign key error)
INSERT INTO order_line (order_id, item_id, quantity, unit_price)
VALUES (1, 4294967295, 1, 1.00);

-- После трёх отказов отдельно выполнить этот контроль:
SELECT COUNT(*) AS stock_rows, SUM(available) AS available_total
FROM stock_item;

SELECT COUNT(*) AS line_rows, SUM(quantity * unit_price) AS historical_total
FROM order_line;
