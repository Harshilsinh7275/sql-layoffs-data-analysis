/* ============================================================
   PROJECT: Layoffs Dataset - Data Cleaning (MySQL)
   PURPOSE: Clean raw layoffs data for analysis (EDA / reporting)

   CLEANING STEPS:
   1) Create staging tables (keep raw data untouched)
   2) Identify & remove duplicates
   3) Standardize text fields (company, industry, country)
   4) Convert date column to proper DATE datatype
   5) Handle NULLs / blanks (industry)
   6) Remove rows with no layoff info
   7) Drop helper columns used for cleaning
   ============================================================ */

-- ------------------------------------------------------------
-- 0) Quick check: view raw data (optional)
-- ------------------------------------------------------------
SELECT *
FROM layoffs;

-- ------------------------------------------------------------
-- 1) Create a staging table (copy raw data into it)
--    This keeps the original "layoffs" table unchanged.
-- ------------------------------------------------------------
CREATE TABLE layoffs_staging LIKE layoffs;

INSERT INTO layoffs_staging
SELECT *
FROM layoffs;

-- ------------------------------------------------------------
-- 2) Remove duplicates
--    Approach:
--      - Create a new staging table with an extra column (row_num)
--      - Assign row numbers to duplicates
--      - Delete rows where row_num > 1
-- ------------------------------------------------------------

-- Create a second staging table that includes row_num
DROP TABLE IF EXISTS layoffs_staging2;

CREATE TABLE layoffs_staging2 (
  company                 TEXT,
  location                TEXT,
  industry                TEXT,
  total_laid_off           INT DEFAULT NULL,
  percentage_laid_off     TEXT,
  `date`                  TEXT,
  stage                   TEXT,
  country                 TEXT,
  funds_raised_millions    INT DEFAULT NULL,
  row_num                  INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Insert data with row_num assigned for duplicate identification
INSERT INTO layoffs_staging2
SELECT
  *,
  ROW_NUMBER() OVER (
    PARTITION BY company, location, industry, total_laid_off,
                 percentage_laid_off, `date`, stage, country,
                 funds_raised_millions
    ORDER BY company
  ) AS row_num
FROM layoffs_staging;

-- Check duplicates (optional)
SELECT *
FROM layoffs_staging2
WHERE row_num > 1;

-- Delete duplicates (keep row_num = 1)
DELETE
FROM layoffs_staging2
WHERE row_num > 1;

-- ------------------------------------------------------------
-- 3) Standardize / clean text fields
-- ------------------------------------------------------------

-- 3.1) Clean company names (remove leading/trailing spaces)
UPDATE layoffs_staging2
SET company = TRIM(company);

-- 3.2) Standardize industry values
-- Example: Crypto, crypto, Crypto Currency → crypto
UPDATE layoffs_staging2
SET industry = 'crypto'
WHERE industry LIKE 'Crypto%';

-- 3.3) Standardize country values
-- Example: "United States." → "United States"
UPDATE layoffs_staging2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%';

-- ------------------------------------------------------------
-- 4) Convert date column from TEXT to DATE
--    Raw format is assumed like: MM/DD/YYYY
-- ------------------------------------------------------------

-- Convert text to date format
UPDATE layoffs_staging2
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y');

-- Now change datatype to DATE
ALTER TABLE layoffs_staging2
MODIFY COLUMN `date` DATE;

-- ------------------------------------------------------------
-- 5) Handle missing / blank values
-- ------------------------------------------------------------

-- Convert blank industry values to NULL
UPDATE layoffs_staging2
SET industry = NULL
WHERE industry = '';

-- Fill missing industry using same company’s known industry
-- If one record has NULL industry but another record for same company has industry,
-- we copy it across.
UPDATE layoffs_staging2 st1
JOIN layoffs_staging2 st2
  ON st1.company = st2.company
SET st1.industry = st2.industry
WHERE st1.industry IS NULL
  AND st2.industry IS NOT NULL;

-- ------------------------------------------------------------
-- 6) Remove rows where both total_laid_off and percentage_laid_off are NULL
--    These rows don't provide layoff info, so they are not useful for analysis.
-- ------------------------------------------------------------
DELETE
FROM layoffs_staging2
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;

-- ------------------------------------------------------------
-- 7) Drop helper column used for duplicate removal
-- ------------------------------------------------------------
ALTER TABLE layoffs_staging2
DROP COLUMN row_num;

-- ------------------------------------------------------------
-- FINAL CHECK: cleaned dataset ready for EDA
-- ------------------------------------------------------------
SELECT *
FROM layoffs_staging2;