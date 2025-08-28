-- Netflix Data Analysis - 60 Minute Webinar SQL Scripts
-- "Dissecting Netflix Data with SQL: What Keeps You Watching"
-- Optimized for focused delivery with core insights

-- ===========================================
-- SECTION 1: ESSENTIAL DATA EXPLORATION
-- ===========================================

-- Core insight: Dataset overview
SELECT 'Total Records' as metric, COUNT(*) as value
FROM netflix_titles
UNION ALL
SELECT 'Movies' as metric, COUNT(*) as value
FROM netflix_titles WHERE type = 'Movie'
UNION ALL
SELECT 'TV Shows' as metric, COUNT(*) as value
FROM netflix_titles WHERE type = 'TV Show'
UNION ALL
SELECT 'Missing Directors' as metric, COUNT(*) as value
FROM netflix_titles WHERE director IS NULL OR director = ''
UNION ALL
SELECT 'Missing Dates' as metric, COUNT(*) as value
FROM netflix_titles WHERE date_added IS NULL;

-- Core insight: Content type strategy
SELECT
    type,
    COUNT(*) as content_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM netflix_titles), 2) as percentage
FROM netflix_titles
GROUP BY type
ORDER BY content_count DESC;

-- ===========================================
-- SECTION 2: GLOBAL STRATEGY ANALYSIS
-- ===========================================

-- Core insight: Geographic content strategy
SELECT
    TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(country, ',', 1), ',', -1)) as primary_country,
    COUNT(*) as title_count,
    SUM(IF(type = 'Movie', 1, 0)) as movies,
    SUM(IF(type = 'TV Show', 1, 0)) as tv_shows,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM netflix_titles WHERE country IS NOT NULL), 2) as percentage
FROM netflix_titles
WHERE country IS NOT NULL AND country != ''
GROUP BY primary_country
ORDER BY title_count DESC
LIMIT 10;

-- Core insight: International vs US content trend
SELECT release_year,
       SUM(IF(country LIKE '%United States%', 1, 0)) as us_content,
       SUM(IF(country NOT LIKE '%United States%' AND country IS NOT NULL, 1, 0)) as international_content,
       COUNT(*) as total_content
FROM netflix_titles
WHERE release_year >= 2015 AND country IS NOT NULL
GROUP BY release_year
ORDER BY release_year;

-- ===========================================
-- SECTION 3: GENRE PSYCHOLOGY (10 minutes)
-- ===========================================

-- Core insight: Primary genre analysis
SELECT
    TRIM(SUBSTRING_INDEX(listed_in, ',', 1)) as primary_genre,
    COUNT(*) as title_count,
    SUM(IF(type = 'Movie', 1, 0)) as movies,
    SUM(IF(type = 'TV Show', 1, 0)) as tv_shows,
    ROUND(AVG(2025 - release_year), 1) as avg_age_years
FROM netflix_titles
WHERE listed_in IS NOT NULL
GROUP BY primary_genre
HAVING title_count >= 100
ORDER BY title_count DESC
LIMIT 15;

-- ===========================================
-- SECTION 4: DURATION PSYCHOLOGY
-- ===========================================

-- Core insight: Movie duration sweet spots
SELECT
    CASE
        WHEN CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) < 90 THEN 'Short (<90min)'
        WHEN CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) BETWEEN 90 AND 120 THEN 'Standard (90-120min)'
        WHEN CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) BETWEEN 120 AND 150 THEN 'Long (120-150min)'
        ELSE 'Very Long (>150min)'
    END as duration_category,
    COUNT(*) as movie_count,
    ROUND(AVG(CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED)), 1) as avg_duration,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) as percentage
FROM netflix_titles
WHERE type = 'Movie' AND duration LIKE '%min%' AND duration REGEXP '^[0-9]+ min$'
GROUP BY duration_category
ORDER BY avg_duration;

-- Core insight: TV show season analysis
SELECT
    CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) as seasons,
    COUNT(*) as show_count,
    ROUND(AVG(2025 - release_year), 1) as avg_content_age,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) as percentage
FROM netflix_titles
WHERE type = 'TV Show' AND duration LIKE '%Season%' AND duration REGEXP '^[0-9]+ Season'
GROUP BY seasons
HAVING seasons <= 10
ORDER BY seasons;

-- ===========================================
-- SECTION 5: TIMING STRATEGY
-- ===========================================

-- Core insight: Strategic content release timing
SELECT
    MONTHNAME(date_added) as month_name,
    MONTH(date_added) as month_num,
    COUNT(*) as titles_added,
    SUM(CASE WHEN type = 'Movie' THEN 1 ELSE 0 END) as movies,
    SUM(CASE WHEN type = 'TV Show' THEN 1 ELSE 0 END) as tv_shows,
    ROUND(AVG(2025 - release_year), 1) as avg_content_age_at_addition
FROM netflix_titles
WHERE date_added IS NOT NULL AND YEAR(date_added) >= 2018
GROUP BY month_num, month_name
ORDER BY titles_added DESC;

-- ===========================================
-- SECTION 6: THE BINGE-WORTHINESS ALGORITHM ⭐ CENTERPIECE
-- ===========================================

-- THE STAR QUERY: Binge-worthiness score calculation
SELECT title,
       type,
       TRIM(SUBSTRING_INDEX(listed_in, ',', 1)) as primary_genre,
       release_year,
       (CASE WHEN type = 'TV Show' THEN 3 ELSE 1 END +
        CASE
            WHEN TRIM(SUBSTRING_INDEX(listed_in, ',', 1)) IN
                 ('Crime TV Shows', 'International TV Shows', 'Dramas', 'Thrillers') THEN 2
            ELSE 0 END +
        CASE
            WHEN (2025 - release_year) <= 3 THEN 2
            WHEN (2025 - release_year) <= 5 THEN 1
            ELSE 0 END +
        CASE WHEN director IS NOT NULL AND director != '' THEN 1 ELSE 0 END) as binge_score
FROM netflix_titles
WHERE listed_in IS NOT NULL AND release_year IS NOT NULL
ORDER BY binge_score DESC, release_year DESC
LIMIT 20;

-- Core insight: Engagement formula breakdown
SELECT
    'Perfect Binge Length' as engagement_factor,
    CONCAT(
        'TV Shows with ',
        ROUND(AVG(CASE WHEN type = 'TV Show' AND CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) BETWEEN 1 AND 3
                       THEN CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) END), 1),
        ' seasons have highest engagement potential'
    ) as insight
FROM netflix_titles
WHERE type = 'TV Show' AND duration LIKE '%Season%'
UNION ALL
SELECT
    'Optimal Movie Length',
    CONCAT(
        ROUND(AVG(CASE WHEN type = 'Movie' AND CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) BETWEEN 90 AND 120
                       THEN CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) END), 0),
        ' minutes is the sweet spot for movie engagement'
    )
FROM netflix_titles
WHERE type = 'Movie' AND duration LIKE '%min%'
UNION ALL
SELECT
    'Global Appeal Formula',
    CONCAT(
        ROUND(SUM(CASE WHEN country NOT LIKE '%United States%' AND country IS NOT NULL THEN 1 ELSE 0 END) * 100.0 /
              SUM(CASE WHEN country IS NOT NULL THEN 1 ELSE 0 END), 1),
        '% international content creates diverse engagement'
    )
FROM netflix_titles;

-- ===========================================
-- SECTION 7: BUSINESS IMPACT SUMMARY
-- ===========================================

-- Final engagement insights
SELECT 'Key Engagement Drivers' as insight_type,
       'TV Shows Dominate' as finding,
       CONCAT(ROUND(SUM(CASE WHEN type = 'TV Show' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1), '%') as value
FROM netflix_titles
UNION ALL
SELECT 'Key Engagement Drivers',
       'International Content Focus',
       CONCAT(ROUND(SUM(CASE WHEN country NOT LIKE '%United States%' AND country IS NOT NULL THEN 1 ELSE 0 END) *
                    100.0 / COUNT(*), 1), '%')
FROM netflix_titles
UNION ALL
SELECT 'Key Engagement Drivers',
       'Fresh Content (≤3 years)',
       CONCAT(ROUND(SUM(CASE WHEN 2025 - release_year <= 3 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1), '%')
FROM netflix_titles
WHERE release_year IS NOT NULL;

-- ===========================================
-- OPTIONAL SECTIONS
-- ===========================================

-- OPTIONAL: More detailed genre analysis
SELECT TRIM(genre) AS genre, COUNT(*) AS total
FROM (SELECT SUBSTRING_INDEX(SUBSTRING_INDEX(listed_in, ',', numbers.n), ',', -1) AS genre
      FROM netflix_titles
               JOIN (SELECT 1 n UNION SELECT 2 UNION SELECT 3 UNION SELECT 4) numbers
                    ON CHAR_LENGTH(listed_in) - CHAR_LENGTH(REPLACE(listed_in, ',', '')) >= numbers.n - 1) AS genres_split
WHERE genre IS NOT NULL AND TRIM(genre) != ''
GROUP BY genre
ORDER BY total DESC
LIMIT 10;


-- OPTIONAL: Director insights
SELECT director,
       COUNT(*) as title_count,
       SUM(IF(type = 'Movie', 1, 0)) as movies,
       SUM(IF(type = 'TV Show', 1, 0)) as tv_shows,
       GROUP_CONCAT(DISTINCT TRIM(SUBSTRING_INDEX(listed_in, ',', 1)) SEPARATOR ', ') as genres
FROM netflix_titles
WHERE director IS NOT NULL AND director != '' AND director != 'Unknown'
  AND director NOT LIKE '%,%'
GROUP BY director
HAVING title_count >= 4
ORDER BY title_count DESC
LIMIT 10;


-- OPTIONAL: Advanced retention scoring
SELECT
    TRIM(SUBSTRING_INDEX(listed_in, ',', 1)) as primary_genre,
    type,
    ROUND(AVG(CASE
        WHEN type = 'TV Show' AND CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) BETWEEN 2 AND 4 THEN 5
        WHEN type = 'TV Show' AND CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) = 1 THEN 4
        WHEN type = 'Movie' AND CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) BETWEEN 90 AND 120 THEN 4
        WHEN type = 'Movie' AND CAST(SUBSTRING_INDEX(duration, ' ', 1) AS UNSIGNED) < 90 THEN 3
        ELSE 2
    END), 2) as retention_score,
    COUNT(*) as content_count
FROM netflix_titles
WHERE listed_in IS NOT NULL
    AND ((type = 'TV Show' AND duration LIKE '%Season%') OR (type = 'Movie' AND duration LIKE '%min%'))
GROUP BY primary_genre, type
HAVING content_count >= 50
ORDER BY retention_score DESC, content_count DESC
LIMIT 15;

