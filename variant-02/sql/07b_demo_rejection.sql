-- Показ отказа импорта на учебной копии pm11_v02_demo.
-- Во всех запросах указана база pm11_v02_demo, поэтому выбранная справа схема не важна.
-- Выполнять блоки по одному: курсор в блок и Ctrl+Enter (в блоке 1 выделить обе строки).

-- Блок 1. Портим две строки в копии: цена «abc» и несуществующий размер 99
UPDATE pm11_v02_demo.stg_products SET price = 'abc' WHERE stg_id = 2;
UPDATE pm11_v02_demo.stg_stock SET size = '99' WHERE stg_id = 3;

-- Блок 2. Диагностика связей: остатки, для которых нет размера в sizes.csv
SELECT s.source_row, s.name, s.size
FROM pm11_v02_demo.stg_stock s
LEFT JOIN pm11_v02_demo.stg_sizes z ON z.label = s.size
WHERE z.stg_id IS NULL;

-- Блок 3. Запуск импорта в копии: он должен отказать
CALL pm11_v02_demo.import_checked();

-- Блок 4а. Журнал отклонений
SELECT source_file, source_row, issue_code, reason, disposition, old_value FROM pm11_v02_demo.import_issue;

-- Блок 4б. В основные таблицы копии ничего не попало
SELECT (SELECT COUNT(*) FROM pm11_v02_demo.product) AS product,
       (SELECT COUNT(*) FROM pm11_v02_demo.stock_item) AS stock_item,
       (SELECT COUNT(*) FROM pm11_v02_demo.order_line) AS order_line;
