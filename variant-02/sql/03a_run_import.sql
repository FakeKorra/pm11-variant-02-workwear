-- Шаг 5. Запуск проверяемого импорта и контроль результата
-- Выполнять после 03_import.sql. Запускать CALL один раз.
USE pm11_v02;

CALL import_checked();

-- Счётчики после импорта (ожидается: 5, 2, 10, 2, 1, 1; сумма остатков 19; историческая сумма 102.00)
SELECT 'product' AS object, COUNT(*) AS n FROM product
UNION ALL SELECT 'size', COUNT(*) FROM size
UNION ALL SELECT 'stock_item', COUNT(*) FROM stock_item
UNION ALL SELECT 'customer', COUNT(*) FROM customer
UNION ALL SELECT 'sales_order', COUNT(*) FROM sales_order
UNION ALL SELECT 'order_line', COUNT(*) FROM order_line
UNION ALL SELECT 'sum_available', SUM(available) FROM stock_item
UNION ALL SELECT 'history_sum', SUM(quantity * unit_price) FROM order_line
UNION ALL SELECT 'import_issue', COUNT(*) FROM import_issue;
