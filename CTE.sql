USE maven_advanced_sql;

-- task: list of biggest orders and count of orders with total_amount > 200
WITH order_amounts AS
		(SELECT order_id, SUM(units*unit_price) AS total_amount_spent
		FROM orders o
		LEFT JOIN products p
			ON o.product_id = p.product_id
		GROUP BY 1
        HAVING SUM(units*unit_price)>200)
SELECT COUNT(*) FROM order_amounts;


-- num_products by factory
WITH fp AS (SELECT factory, product_name FROM products),
	 fn AS (SELECT factory, COUNT(product_name) AS num_products FROM products GROUP BY 1)
     
SELECT fp.factory, fp.product_name, fn.num_products 
FROM fp JOIN fn
	ON fp.factory=fn.factory
ORDER BY factory;

