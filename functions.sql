

-- bins of how much customers spent
WITH total_sp AS (SELECT o.customer_id, SUM(p.unit_price * o.units) AS total_spend
				  FROM orders o
				  LEFT JOIN products p
				  ON o.product_id = p.product_id
				  GROUP BY 1)
SELECT FLOOR(total_spend/10) AS total_spend_bin, COUNT(customer_id) AS num_customers
FROM total_sp
GROUP BY 1
ORDER BY 1;


-- orders and ship dates
SELECT order_id, order_date,
		DATE_ADD(order_date, INTERVAL 2 DAY) AS ship_date
FROM orders
WHERE order_date BETWEEN '2024-4-1' AND '2024-7-1'   ;-- Q2

-- update product ID
SELECT factory, product_id,
	   CONCAT(REPLACE(REPLACE(factory, "'", ''), ' ','-'), '-', product_id) AS factory_product_id
FROM products
ORDER BY factory, product_id;

-- remove "Wonka Bar" from product names
SELECT product_name,
		CASE WHEN INSTR(product_name, '-') = 0 THEN product_name
        ELSE SUBSTR(product_name, INSTR(product_name, '-')+2) END 
        AS updated_product_name
FROM products;

SELECT product_name,
	   REPLACE(product_name, 'Wonka Bar -', '') AS new_product_name
FROM products;


-- assign division to new products
WITH pr_by_div AS (SELECT factory, division, COUNT(product_name) AS num_of_products
					FROM products
                    WHERE division IS NOT NULL
					GROUP BY factory, division),
	max_by_div AS (SELECT factory, MAX(num_of_products) AS max_products_by_division
					FROM pr_by_div
					GROUP BY 1
					ORDER BY factory),
	div_top AS (SELECT p.factory, p.division AS division_top
				  FROM pr_by_div p
				  JOIN max_by_div m
				  ON p.factory=m.factory
				  WHERE p.num_of_products = m.max_products_by_division)
SELECT p.product_name, p.factory, p.division,
		COALESCE(p.division, 'Other') AS division_other,
        COALESCE(p.division, d.division_top) AS division_top
FROM products p
LEFT JOIN div_top d ON p.factory=d.factory;



WITH pr_by_div AS (SELECT factory, division, COUNT(product_name) AS num_of_products
					FROM products
                    WHERE division IS NOT NULL
					GROUP BY factory, division)
SELECT factory, division, num_of_products,
	   ROW_NUMBER() OVER(PARTITION BY factory ORDER BY num_of_products DESC) AS top_div
FROM pr_by_div
;