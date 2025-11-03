USE maven_advanced_sql;

-- select only unique values

SELECT DISTINCT id, student_name, email FROM students;
SELECT id, student_name, email
FROM
(SELECT id, student_name, email,
		ROW_NUMBER() OVER(PARTITION BY student_name ORDER BY id DESC) AS records
FROM students) AS sr
WHERE records=1;


-- students highest grade and glass

-- window function
WITH top_grade AS (SELECT id, student_name, final_grade, class_name,
					DENSE_RANK() OVER(PARTITION BY student_name ORDER BY final_grade DESC) AS grade_rank
					FROM student_grades sg
					JOIN students s
					ON sg.student_id=s.id
					WHERE final_grade IS NOT NULL)
SELECT id, student_name, final_grade, class_name
FROM top_grade
WHERE grade_rank = 1
ORDER BY id;

-- join and group
WITH top_grade AS (SELECT id, student_name, MAX(final_grade) AS top_grade
					FROM student_grades sg
					JOIN students s
					ON sg.student_id=s.id
					WHERE final_grade IS NOT NULL
					GROUP BY 1,2)
SELECT id, student_name, top_grade, class_name
FROM top_grade tp
LEFT JOIN student_grades sg
	ON tp.id=sg.student_id
	AND tp.top_grade=sg.final_grade
ORDER BY id;


-- summary table with average grades by departments and levels
SELECT sg.department,
		ROUND(AVG(CASE WHEN grade_level = 9 THEN final_grade END)) AS 'freshman',
        ROUND(AVG(CASE WHEN grade_level = 10 THEN final_grade END)) AS 'sophomore',
        ROUND(AVG(CASE WHEN grade_level = 11 THEN final_grade END)) AS 'junior',
        ROUND(AVG(CASE WHEN grade_level = 12 THEN final_grade END)) AS 'senior'
FROM student_grades sg
LEFT JOIN students s
ON sg.student_id=s.id
GROUP BY 1
ORDER BY 1;

-- monthly sales report: rolling calculations

WITH ts AS (SELECT  YEAR(order_date) AS yr, 
			MONTH(order_date) AS mnth,
			SUM(units * unit_price) AS total_sales
			FROM orders o
			LEFT JOIN products p
			ON o.product_id=p.product_id
			GROUP BY 1,2)
SELECT yr, mnth, total_sales,
	   SUM(total_sales) OVER(ORDER BY yr,mnth) AS cumulative_sum,
       AVG(total_sales) OVER(ORDER BY yr,mnth
			ROWS BETWEEN 5 PRECEDING AND CURRENT ROW) AS six_month_ma
FROM ts
;
