USE maven_advanced_sql;

-- add number to a transaction for a particular customer
SELECT customer_id, order_id, order_date, transaction_id,
		ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY transaction_id) AS transaction_number
FROM orders
ORDER BY customer_id, transaction_id;

-- product rank for most popular product in an order
SELECT order_id, product_id, units,
	   DENSE_RANK() OVER(PARTITION BY order_id ORDER BY units DESC) AS product_rank
FROM orders
ORDER BY order_id DESC, product_rank;

-- list of the 2nd most popular product within each order
SELECT order_id, product_id, units FROM
(SELECT  order_id,
		product_id,
        units,
        NTH_VALUE(product_id, 2) OVER(PARTITION BY order_id ORDER BY units DESC) AS second_popular
FROM orders
ORDER BY order_id) AS s
WHERE product_id = second_popular;

-- number of orders and change per customer
SELECT customer_id, order_id, total_units,
	prior_units,
    total_units - prior_units AS diff_units
FROM
	(SELECT
		customer_id, order_id, total_units,
		LAG(total_units) OVER(PARTITION BY customer_id ORDER BY min_id) AS prior_units
	FROM 
		(SELECT customer_id, order_id, MIN(transaction_id) as min_id,
			SUM(units) as total_units
		FROM orders
		GROUP BY customer_id, order_id
		ORDER BY customer_id, min_id) 
	AS tu
) AS diff_units; 


-- top 1% of customers by their spent
WITH cs AS (SELECT o.customer_id, SUM(p.unit_price*o.units) AS total_spent
			FROM orders o
			LEFT JOIN products p
				ON o.product_id=p.product_id
			GROUP BY 1),
	100_pct AS (SELECT customer_id, total_spent,
				NTILE(100) OVER(ORDER BY total_spent DESC) AS 100_pct
				FROM cs)
SELECT *
FROM 100_pct
WHERE 100_pct = 1;



