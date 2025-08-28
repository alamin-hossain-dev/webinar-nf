-- Netflix Data Import Script
-- This script properly handles the CSV import without truncation errors

-- Drop table if exists to start fresh
DROP TABLE IF EXISTS netflix_titles;

-- Create the netflix_titles table with proper column definitions
CREATE TABLE netflix_titles (
    show_id VARCHAR(20) PRIMARY KEY,
    type VARCHAR(20) NOT NULL,
    title VARCHAR(500) NOT NULL,
    director TEXT,
    cast TEXT,
    country TEXT,
    date_added VARCHAR(50),
    release_year INT,
    rating VARCHAR(20),
    duration VARCHAR(50),
    listed_in TEXT,
    description TEXT
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Check MySQL secure_file_priv setting
SHOW VARIABLES LIKE 'secure_file_priv';

-- Import data with proper field handling
-- Make sure your CSV file is in the MySQL uploads directory
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/netflix_titles.csv'
INTO TABLE netflix_titles
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(show_id, type, title, @director, @cast, @country, @date_added, @release_year, @rating, @duration, @listed_in, @description)
SET
    director = NULLIF(TRIM(@director), ''),
    cast = NULLIF(TRIM(@cast), ''),
    country = NULLIF(TRIM(@country), ''),
    date_added = NULLIF(TRIM(@date_added), ''),
    release_year = NULLIF(@release_year, ''),
    rating = NULLIF(TRIM(@rating), ''),
    duration = NULLIF(TRIM(@duration), ''),
    listed_in = NULLIF(TRIM(@listed_in), ''),
    description = NULLIF(TRIM(@description), '');

-- Verify the import
SELECT COUNT(*) as total_records FROM netflix_titles;

-- Show sample data
SELECT * FROM netflix_titles LIMIT 5;

-- Disable safe updates to allow the update operation (optional, depending on your MySQL settings)
SET SQL_SAFE_UPDATES = 0;

-- Step 3: Convert the date column
UPDATE netflix_titles
SET date_added = DATE_FORMAT(STR_TO_DATE(date_added, '%M %d, %Y'), '%Y-%m-%d')
WHERE date_added IS NOT NULL
  AND date_added != '';

-- Re-enable safe updates (optional if you disabled it earlier)
SET SQL_SAFE_UPDATES = 1;

-- Step 4: Change column back to DATE type
ALTER TABLE netflix_titles
    MODIFY COLUMN date_added DATE;

-- Check for any potential issues
SELECT
    COUNT(*) as total_records,
    COUNT(DISTINCT show_id) as unique_show_ids,
    COUNT(*) - COUNT(director) as missing_directors,
    COUNT(*) - COUNT(cast) as missing_cast,
    COUNT(*) - COUNT(country) as missing_countries
FROM netflix_titles;
