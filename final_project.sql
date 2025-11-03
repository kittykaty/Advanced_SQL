-- PART I: SCHOOL ANALYSIS
-- 1. View the schools and school details tables
SELECT * FROM schools;
SELECT * FROM school_details;

-- 2. In each decade, how many schools were there that produced players?
SELECT  FLOOR(yearID/10)*10 AS decade,
		COUNT(DISTINCT schoolID) as num_schools
FROM schools
GROUP BY 1
ORDER BY 1;

-- 3. What are the names of the top 5 schools that produced the most players?
SELECT name_full, COUNT(DISTINCT playerID) AS num_of_players
FROM schools s
LEFT JOIN school_details sd
	ON s.schoolID=sd.schoolID
GROUP BY 1
ORDER BY num_of_players DESC
LIMIT 5;

-- 4. For each decade, what were the names of the top 3 schools that produced the most players?
WITH decades AS (SELECT FLOOR(s.yearID/10)*10 AS decade, sd.name_full, COUNT(DISTINCT s.playerID) AS num_of_players
					FROM schools s
					JOIN school_details sd
					ON s.schoolID=sd.schoolID
                    GROUP BY 2,1),
     rn_by_dec AS (SELECT decade, name_full, num_of_players,
					ROW_NUMBER() OVER(PARTITION BY decade ORDER BY num_of_players DESC) AS rn
					FROM decades)
SELECT decade, name_full, num_of_players
FROM rn_by_dec
WHERE rn IN (1,2,3)
ORDER BY decade DESC, rn
;


-- PART II: SALARY ANALYSIS
-- 1. View the salaries table
SELECT * FROM salaries;

-- 2. Return the top 20% of teams in terms of average annual spending
WITH ys AS (SELECT teamID, yearID, SUM(salary) AS yearly_spending
			FROM salaries
			GROUP BY teamID, yearID),
	avg_sp AS (SELECT teamID, yearID, yearly_spending,
			ROUND(AVG(yearly_spending) OVER(PARTITION BY teamID ORDER BY yearID)/1000000,1) AS avg_spending
			FROM ys),
	ntiles AS (SELECT teamID, yearID, yearly_spending, avg_spending,
			NTILE(5) OVER(PARTITION BY yearID ORDER BY yearID, avg_spending DESC) AS ntiles
			FROM avg_sp)
SELECT yearID, teamID, avg_spending
FROM ntiles
WHERE ntiles=1;

-- alternative approach, avg spend millions overall (not by year)
WITH ys AS (SELECT teamID, yearID, SUM(salary) AS yearly_spending
			FROM salaries
			GROUP BY teamID, yearID),
	av_s AS (SELECT teamID, ROUND(AVG(yearly_spending)/1000000,1) AS avg_sp_mill
			FROM ys
			GROUP BY teamID),
	ntiles AS (SELECT  teamID, avg_sp_mill,
			NTILE(5) OVER (ORDER BY avg_sp_mill DESC) AS ntiles
			FROM av_s)
SELECT teamID, avg_sp_mill
FROM ntiles
WHERE ntiles = 1
ORDER BY 2 DESC
;


-- 3. For each team, show the cumulative sum of spending over the years
WITH ys AS (SELECT teamID, yearID, SUM(salary) AS yearly_spending
			FROM salaries
			GROUP BY teamID, yearID
			ORDER BY teamID, yearID)
SELECT teamID, yearID,
		ROUND(SUM(yearly_spending) OVER(PARTITION BY teamID ORDER BY yearID)/1000000,1) AS cumulative_sum
FROM ys;

-- 4. Return the first year that each team's cumulative spending surpassed 1 billion
WITH ys AS (SELECT teamID, yearID, SUM(salary) AS yearly_spending
			FROM salaries
			GROUP BY teamID, yearID
			ORDER BY teamID, yearID),
	 cs AS (SELECT teamID, yearID, yearly_spending,
			SUM(yearly_spending) OVER(PARTITION BY teamID ORDER BY yearID) AS cumulative_sum
            FROM ys)
SELECT teamID, MIN(yearID) AS yearID
FROM cs  
WHERE cumulative_sum / 1000000000 >= 1
GROUP BY teamID   
;
-- alternative approach with teamID, yearID and spending
WITH ys AS (SELECT teamID, yearID, SUM(salary) AS yearly_spending
			FROM salaries
			GROUP BY teamID, yearID
			ORDER BY teamID, yearID),
	 cs AS (SELECT teamID, yearID, yearly_spending,
			SUM(yearly_spending) OVER(PARTITION BY teamID ORDER BY yearID) AS cumulative_sum
            FROM ys),
	bs AS (SELECT teamID, yearID, ROUND(cumulative_sum / 1000000000, 2) AS cumulative_sum_billions
			FROM cs  
			WHERE cumulative_sum / 1000000000 >= 1),
	rn AS (SELECT teamID, yearID, cumulative_sum_billions,
			ROW_NUMBER() OVER(PARTITION BY teamID ORDER BY yearID) AS rn
			FROM bs)
SELECT teamID, yearID, cumulative_sum_billions
FROM rn
WHERE rn=1;
;


-- PART III: PLAYER CAREER ANALYSIS
-- 1. View the players table and find the number of players in the table
SELECT * FROM players;
SELECT COUNT(DISTINCT playerID) AS num_of_players
FROM players;

-- 2. For each player, calculate their age at their first game, their last game, and their career length (all in years). Sort from longest career to shortest career.
SELECT
	playerID,
	YEAR(debut)-birthYear AS fg_age,
    YEAR(finalGame)-birthYear AS lg_age,
    ROUND(DATEDIFF(finalGame, debut)/365) AS career_length_yr
FROM players;

-- alternative approach with datediff
SELECT
	playerID,
	ROUND(DATEDIFF(debut, CAST(CONCAT(birthYear,'-', birthMonth,'-', birthDay) AS date))/365) AS fg_age,
    ROUND(DATEDIFF(finalGame, CAST(CONCAT(birthYear,'-', birthMonth,'-', birthDay) AS date))/365) AS lg_age,
    ROUND(DATEDIFF(finalGame, debut)/365) AS career_length_yr
FROM players;

-- 3. What team did each player play on for their starting and ending years?
SELECT p.nameGiven, 
	   s.teamID AS debut_team, s.yearID AS debut_year,
       e.teamID AS end_team, e.yearID AS end_year
FROM players p
	JOIN salaries s
	ON p.playerID=s.playerID
	AND YEAR(p.debut)=s.yearID
		JOIN salaries e
		ON p.playerID=e.playerID
		AND YEAR(p.finalGame)=e.yearID;

-- alternative approach by taking the first and last year players were within a Team
WITH yr_in_team AS (SELECT playerID, MIN(yearID) AS debut_yr_in_team, MAX(yearID) AS end_yr_in_team
					FROM salaries
					GROUP BY 1),
	debut_team AS (SELECT y.playerID, debut_yr_in_team, teamID AS debut_team
					FROM salaries s
					JOIN yr_in_team y
					ON s.playerID=y.playerID
					WHERE y.debut_yr_in_team=yearID),
	final_team AS (SELECT y.playerID, end_yr_in_team, teamID AS final_team
					FROM salaries s
					JOIN yr_in_team y
					ON s.playerID=y.playerID
					WHERE y.end_yr_in_team=yearID),
	deb_fin_team AS (SELECT dt.playerID, debut_yr_in_team, debut_team, end_yr_in_team, final_team
					FROM debut_team dt
					JOIN final_team ft
					ON dt.playerID=ft.playerID)
SELECT nameGiven, debut_yr_in_team, debut_team, end_yr_in_team, final_team
FROM deb_fin_team d
JOIN players p
ON d.playerID=p.playerID
;

-- 4. How many players started and ended on the same team and also played for over a decade?
SELECT *
FROM 
	(SELECT p.nameGiven, 
	   s.teamID AS debut_team, s.yearID AS debut_year,
       e.teamID AS end_team, e.yearID AS end_year
		FROM players p
			JOIN salaries s
			ON p.playerID=s.playerID
			AND YEAR(p.debut)=s.yearID
				JOIN salaries e
				ON p.playerID=e.playerID
				AND YEAR(p.finalGame)=e.yearID) AS pl
WHERE debut_team=end_team
AND end_year-debut_year >= 10;

-- alternative approach by taking the first and last year players were within a Team
WITH yr_in_team AS (SELECT playerID, MIN(yearID) AS debut_yr_in_team, MAX(yearID) AS end_yr_in_team
					FROM salaries
					GROUP BY 1),
	debut_team AS (SELECT y.playerID, debut_yr_in_team, teamID AS debut_team
					FROM salaries s
					JOIN yr_in_team y
					ON s.playerID=y.playerID
					WHERE y.debut_yr_in_team=yearID),
	final_team AS (SELECT y.playerID, end_yr_in_team, teamID AS final_team
					FROM salaries s
					JOIN yr_in_team y
					ON s.playerID=y.playerID
					WHERE y.end_yr_in_team=yearID),
	deb_fin_team AS (SELECT dt.playerID, debut_yr_in_team, debut_team, end_yr_in_team, final_team
					FROM debut_team dt
					JOIN final_team ft
					ON dt.playerID=ft.playerID),
		pl_teams AS (SELECT nameGiven, debut_yr_in_team, debut_team, end_yr_in_team, final_team
					FROM deb_fin_team d
					JOIN players p
					ON d.playerID=p.playerID)
SELECT *
FROM pl_teams
WHERE debut_team=final_team
AND (end_yr_in_team-debut_yr_in_team) >=10;




-- PART IV: PLAYER COMPARISON ANALYSIS
-- 1. View the players table
SELECT * FROM players;
-- 2. Which players have the same birthday?
WITH pl_birth AS (SELECT nameGiven,
				  CAST(CONCAT(birthYear,'-', birthMonth,'-', birthDay) AS date) AS birthday
				  FROM players
                  WHERE CAST(CONCAT(birthYear,'-', birthMonth,'-', birthDay) AS date) IS NOT NULL)
SELECT birthday, GROUP_CONCAT(nameGiven SEPARATOR ', ') AS players
FROM pl_birth
GROUP BY 1
;

-- 3. Create a summary table that shows for each team, what percent of players bat right, left and both
SELECT s.teamID,
	   ROUND(SUM(CASE WHEN bats='R' THEN 1 ELSE 0 END)/COUNT(p.playerID)*100,1) AS "right",
       ROUND(SUM(CASE WHEN bats='L' THEN 1 ELSE 0 END)/COUNT(p.playerID)*100,1) AS "left",
       ROUND(SUM(CASE WHEN bats='B' THEN 1 ELSE 0 END)/COUNT(p.playerID)*100,1) AS "both"
 FROM players p
	 JOIN salaries s
	 ON p.playerID=s.playerID
 GROUP BY 1;


-- 4. How have average height and weight at debut game changed over the years, and what's the decade-over-decade difference?
WITH avg_hw AS (SELECT YEAR(debut) AS deb_year, AVG(weight) AS av_w, AVG(height) AS av_h
				FROM players
				WHERE YEAR(debut) IS NOT NULL
				GROUP BY 1)
SELECT deb_year,
	   av_h - LAG(av_h) OVER(ORDER BY deb_year) AS h_diff,
	   av_w - LAG(av_w) OVER(ORDER BY deb_year) AS w_diff
FROM avg_hw
;

-- for decades
WITH avg_hw AS (SELECT FLOOR(YEAR(debut)/10)*10 AS decade, AVG(weight) AS av_w, AVG(height) AS av_h
				FROM players
				WHERE YEAR(debut) IS NOT NULL
				GROUP BY 1)
SELECT decade,
	   av_h - LAG(av_h) OVER(ORDER BY decade) AS h_diff,
	   av_w - LAG(av_w) OVER(ORDER BY decade) AS w_diff
FROM avg_hw
;






