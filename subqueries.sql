USE maven_advanced_sql;

-- product price and diff from avg
SELECT product_id, unit_price,
	ROUND(unit_price - (SELECT AVG(unit_price) FROM products),2) AS diff_from_avg
FROM products
ORDER BY unit_price DESC;

-- num_products by factory
SELECT fp.factory, fp.product_name, fn.num_products 
FROM
(SELECT factory, product_name FROM products) fp
JOIN
(SELECT factory, COUNT(product_name) AS num_products FROM products GROUP BY 1) fn
ON fp.factory=fn.factory;




-- identify lower priced products for producing
SELECT * 
FROM products
WHERE unit_price <
	ALL (SELECT unit_price 
		FROM products
		WHERE lower(factory) = "wicked choccy's");
     