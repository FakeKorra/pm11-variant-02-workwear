-- Проверка исторической цены: изменение прайса не должно менять сумму старого заказа.
USE pm11_v02;

-- Блок 1. До изменения: цена в прайсе и сумма заказа
SELECT p.name AS product,
       p.price AS current_price,
       ol.unit_price AS price_in_order,
       (SELECT SUM(quantity * unit_price) FROM order_line) AS historical_total
FROM order_line ol
JOIN stock_item si ON si.item_id = ol.item_id
JOIN product p ON p.product_id = si.product_id;

-- Блок 2. Меняем цену модели «Куртка монтажника» в прайсе
UPDATE product SET price = 150.00 WHERE name = 'Куртка монтажника';

-- Блок 3. После изменения: тот же запрос, что в блоке 1
SELECT p.name AS product,
       p.price AS current_price,
       ol.unit_price AS price_in_order,
       (SELECT SUM(quantity * unit_price) FROM order_line) AS historical_total
FROM order_line ol
JOIN stock_item si ON si.item_id = ol.item_id
JOIN product p ON p.product_id = si.product_id;

-- Блок 4. Возвращаем исходную цену, чтобы данные совпадали с products.csv
UPDATE product SET price = 102.00 WHERE name = 'Куртка монтажника';
