-- Возврат рабочих промежуточных данных pm11_v02 к значениям из CSV
UPDATE pm11_v02.stg_products SET price = '22' WHERE stg_id = 2;
UPDATE pm11_v02.stg_stock SET size = '48' WHERE stg_id = 3;
SELECT (SELECT price FROM pm11_v02.stg_products WHERE stg_id = 2) AS price_2,
       (SELECT size FROM pm11_v02.stg_stock WHERE stg_id = 3) AS size_3;
