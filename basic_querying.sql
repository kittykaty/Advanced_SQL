use maven_advanced_sql;

-- 1 discrepancy between order and product
SELECT p.product_id, p.product_name, o.product_id as product_id_in_orders
FROM products p
LEFT JOIN orders o
	ON p.product_id=o.product_id
WHERE o.product_id IS NULL;


-- 2 compare product prices
SELECT p1.product_name, p1.unit_price,
	p2.product_name, p2.unit_price,
	p2.unit_price - p1.unit_price AS price_diff
FROM products p1 CROSS JOIN products p2
WHERE ABS( p2.unit_price - p1.unit_price) <0.25
	  AND p1.product_name < p2.product_name
ORDER BY price_diff DESC;