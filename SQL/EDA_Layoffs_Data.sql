/* ============================================================
   PROJECT: Layoffs Dataset - Exploratory Data Analysis (EDA)
   PURPOSE: Identify trends, patterns, and insights from cleaned data
   TABLE USED: layoffs_staging2
   ============================================================ */


-- ------------------------------------------------------------
-- 1) Initial Data Overview
-- ------------------------------------------------------------

-- View cleaned dataset
SELECT *
FROM layoffs_staging2;

-- Check for remaining null layoff values
SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL
   OR percentage_laid_off IS NULL;


-- ------------------------------------------------------------
-- 2) Maximum Layoffs (Peak Values)
-- ------------------------------------------------------------

-- Largest single layoff event & highest percentage laid off
SELECT MAX(total_laid_off) AS max_laid_off,
       MAX(percentage_laid_off) AS max_percentage
FROM layoffs_staging2;


-- Companies that laid off 100% of employees
SELECT *
FROM layoffs_staging2
WHERE percentage_laid_off = 1
ORDER BY funds_raised_millions DESC;


-- ------------------------------------------------------------
-- 3) Company-Level Analysis
-- ------------------------------------------------------------

-- Total layoffs by company (descending)
SELECT company,
       SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY company
ORDER BY total_laid_off DESC;


-- ------------------------------------------------------------
-- 4) Time-Based Analysis
-- ------------------------------------------------------------

-- Date range of dataset
SELECT MIN(`date`) AS start_date,
       MAX(`date`) AS end_date
FROM layoffs_staging2;


-- Total layoffs per day
SELECT `date`,
       SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY `date`
ORDER BY `date` DESC;


-- Total layoffs per year
SELECT YEAR(`date`) AS year,
       SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY YEAR(`date`)
ORDER BY year DESC;


-- Monthly layoffs (formatted properly using DATE_FORMAT)
SELECT DATE_FORMAT(`date`, '%Y-%m') AS month,
       SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY month
ORDER BY month ASC;


-- Rolling cumulative layoffs over time
WITH monthly_totals AS (
    SELECT DATE_FORMAT(`date`, '%Y-%m') AS month,
           SUM(total_laid_off) AS total_laid_off
    FROM layoffs_staging2
    GROUP BY month
)
SELECT month,
       total_laid_off,
       SUM(total_laid_off) OVER (ORDER BY month) AS rolling_total
FROM monthly_totals;


-- ------------------------------------------------------------
-- 5) Country & Industry Analysis
-- ------------------------------------------------------------

-- Total layoffs by country
SELECT country,
       SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY country
ORDER BY total_laid_off DESC;


-- Layoffs by funding stage
SELECT stage,
       SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY stage
ORDER BY total_laid_off DESC;


-- ------------------------------------------------------------
-- 6) Company-Year Analysis
-- ------------------------------------------------------------

-- Total layoffs by company per year
SELECT company,
       YEAR(`date`) AS year,
       SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY company, YEAR(`date`)
ORDER BY total_laid_off DESC;


-- Top 5 companies per year (based on layoffs)
WITH company_year AS (
    SELECT company,
           YEAR(`date`) AS year,
           SUM(total_laid_off) AS total_laid_off
    FROM layoffs_staging2
    GROUP BY company, YEAR(`date`)
),
company_year_rank AS (
    SELECT *,
           DENSE_RANK() OVER (PARTITION BY year ORDER BY total_laid_off DESC) AS ranking
    FROM company_year
    WHERE year IS NOT NULL
)
SELECT *
FROM company_year_rank
WHERE ranking <= 5;