-- Netflix Content Recommendation System - SQL Implementation

-- ===========================================
-- METHOD 1: Content-Based Similarity Scoring
-- ===========================================

-- Function equivalent: recommend_10(title)
-- Replace 'Stranger Things' with any title from the database
SET @input_title = 'Stranger Things';

WITH target_content AS (
    -- Get the attributes of the input title
    SELECT
        show_id,
        type,
        title,
        TRIM(SUBSTRING_INDEX(listed_in, ',', 1)) as primary_genre,
        TRIM(SUBSTRING_INDEX(country, ',', 1)) as primary_country,
        rating,
        release_year,
        listed_in,
        country,
        director,
        cast
    FROM netflix_titles
    WHERE title COLLATE utf8mb4_unicode_ci = @input_title COLLATE utf8mb4_unicode_ci
    LIMIT 1
),
similarity_scores AS (
    SELECT
        nt.title,
        nt.type,
        nt.release_year,
        TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) as primary_genre,
        TRIM(SUBSTRING_INDEX(nt.country, ',', 1)) as primary_country,
        nt.rating,
        nt.description,
        -- Calculate similarity score (0-100 points possible)
        (
            -- Genre match (30 points)
            CASE
                WHEN TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci = tc.primary_genre COLLATE utf8mb4_unicode_ci THEN 30
                WHEN nt.listed_in COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', tc.primary_genre COLLATE utf8mb4_unicode_ci, '%') THEN 20
                WHEN tc.listed_in COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci, '%') THEN 15
                ELSE 0
            END +
            -- Type match (20 points)
            CASE WHEN nt.type COLLATE utf8mb4_unicode_ci = tc.type COLLATE utf8mb4_unicode_ci THEN 20 ELSE 0 END +
            -- Rating match (15 points)
            CASE
                WHEN nt.rating COLLATE utf8mb4_unicode_ci = tc.rating COLLATE utf8mb4_unicode_ci THEN 15
                WHEN nt.rating COLLATE utf8mb4_unicode_ci IN ('TV-MA', 'R') AND tc.rating COLLATE utf8mb4_unicode_ci IN ('TV-MA', 'R') THEN 10
                WHEN nt.rating COLLATE utf8mb4_unicode_ci IN ('TV-14', 'PG-13') AND tc.rating COLLATE utf8mb4_unicode_ci IN ('TV-14', 'PG-13') THEN 10
                WHEN nt.rating COLLATE utf8mb4_unicode_ci IN ('TV-Y', 'G', 'PG') AND tc.rating COLLATE utf8mb4_unicode_ci IN ('TV-Y', 'G', 'PG') THEN 10
                ELSE 0
            END +
            -- Release year proximity (15 points)
            CASE
                WHEN ABS(nt.release_year - tc.release_year) <= 2 THEN 15
                WHEN ABS(nt.release_year - tc.release_year) <= 5 THEN 10
                WHEN ABS(nt.release_year - tc.release_year) <= 10 THEN 5
                ELSE 0
            END +
            -- Country match (10 points)
            CASE
                WHEN TRIM(SUBSTRING_INDEX(nt.country, ',', 1)) COLLATE utf8mb4_unicode_ci = tc.primary_country COLLATE utf8mb4_unicode_ci THEN 10
                WHEN nt.country COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', tc.primary_country COLLATE utf8mb4_unicode_ci, '%') THEN 7
                WHEN tc.country COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', TRIM(SUBSTRING_INDEX(nt.country, ',', 1)) COLLATE utf8mb4_unicode_ci, '%') THEN 5
                ELSE 0
            END +
            -- Director overlap (10 points)
            CASE
                WHEN nt.director IS NOT NULL AND tc.director IS NOT NULL
                     AND nt.director COLLATE utf8mb4_unicode_ci = tc.director COLLATE utf8mb4_unicode_ci THEN 10
                WHEN nt.director IS NOT NULL AND tc.director IS NOT NULL
                     AND (nt.director COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', SUBSTRING_INDEX(tc.director, ',', 1) COLLATE utf8mb4_unicode_ci, '%')
                          OR tc.director COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', SUBSTRING_INDEX(nt.director, ',', 1) COLLATE utf8mb4_unicode_ci, '%')) THEN 7
                ELSE 0
            END
        ) as similarity_score
    FROM netflix_titles nt
    CROSS JOIN target_content tc
    WHERE nt.title COLLATE utf8mb4_unicode_ci != tc.title COLLATE utf8mb4_unicode_ci  -- Exclude the input title itself
)
SELECT
    title,
    type,
    primary_genre,
    release_year,
    rating,
    similarity_score,
    CASE
        WHEN similarity_score >= 70 THEN 'Excellent Match'
        WHEN similarity_score >= 50 THEN 'Good Match'
        WHEN similarity_score >= 30 THEN 'Fair Match'
        ELSE 'Weak Match'
    END as match_quality
FROM similarity_scores
WHERE similarity_score > 0
ORDER BY similarity_score DESC, release_year DESC
LIMIT 10;

-- ===========================================
-- METHOD 2: Genre-Based Recommendations
-- ===========================================

-- Simpler approach focusing primarily on genre similarity
SET @input_title_simple = 'The Crown';

SELECT
    nt2.title,
    nt2.type,
    nt2.release_year,
    TRIM(SUBSTRING_INDEX(nt2.listed_in, ',', 1)) as genre,
    nt2.rating,
    'Genre-based recommendation' as recommendation_type
FROM netflix_titles nt1
JOIN netflix_titles nt2 ON (
    TRIM(SUBSTRING_INDEX(nt1.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci = TRIM(SUBSTRING_INDEX(nt2.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci
    AND nt1.type COLLATE utf8mb4_unicode_ci = nt2.type COLLATE utf8mb4_unicode_ci
    AND nt1.title COLLATE utf8mb4_unicode_ci != nt2.title COLLATE utf8mb4_unicode_ci
)
WHERE nt1.title COLLATE utf8mb4_unicode_ci = @input_title_simple COLLATE utf8mb4_unicode_ci
ORDER BY
    ABS(nt2.release_year - nt1.release_year),
    nt2.release_year DESC
LIMIT 10;

-- ===========================================
-- METHOD 3: Advanced Multi-Attribute Matching
-- ===========================================

-- Most sophisticated approach with weighted scoring
SET @target_title = 'Breaking Bad';

WITH target_attributes AS (
    SELECT
        title,
        type,
        listed_in,
        country,
        rating,
        release_year,
        director,
        cast,
        -- Extract multiple genres
        TRIM(SUBSTRING_INDEX(listed_in, ',', 1)) as genre1,
        CASE
            WHEN LOCATE(',', listed_in) > 0 THEN
                TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(listed_in, ',', 2), ',', -1))
            ELSE NULL
        END as genre2,
        CASE
            WHEN LOCATE(',', listed_in) > 0 AND LOCATE(',', listed_in, LOCATE(',', listed_in) + 1) > 0 THEN
                TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(listed_in, ',', 3), ',', -1))
            ELSE NULL
        END as genre3
    FROM netflix_titles
    WHERE title COLLATE utf8mb4_unicode_ci = @target_title COLLATE utf8mb4_unicode_ci
),
recommendations AS (
    SELECT
        nt.title,
        nt.type,
        nt.release_year,
        nt.rating,
        TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) as primary_genre,
        -- Advanced similarity calculation
        (
            -- Primary genre exact match (25 points)
            CASE WHEN TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci = ta.genre1 COLLATE utf8mb4_unicode_ci THEN 25 ELSE 0 END +
            -- Secondary genre matches (15 points each)
            CASE WHEN TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci = ta.genre2 COLLATE utf8mb4_unicode_ci THEN 15 ELSE 0 END +
            CASE WHEN TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci = ta.genre3 COLLATE utf8mb4_unicode_ci THEN 15 ELSE 0 END +
            -- Genre overlap in full list (10 points)
            CASE WHEN nt.listed_in COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', ta.genre1 COLLATE utf8mb4_unicode_ci, '%') AND nt.listed_in COLLATE utf8mb4_unicode_ci != ta.listed_in COLLATE utf8mb4_unicode_ci THEN 10 ELSE 0 END +
            -- Type match (20 points)
            CASE WHEN nt.type COLLATE utf8mb4_unicode_ci = ta.type COLLATE utf8mb4_unicode_ci THEN 20 ELSE 0 END +
            -- Rating compatibility (15 points)
            CASE
                WHEN nt.rating COLLATE utf8mb4_unicode_ci = ta.rating COLLATE utf8mb4_unicode_ci THEN 15
                WHEN (nt.rating COLLATE utf8mb4_unicode_ci IN ('TV-MA', 'R') AND ta.rating COLLATE utf8mb4_unicode_ci IN ('TV-MA', 'R')) THEN 12
                WHEN (nt.rating COLLATE utf8mb4_unicode_ci IN ('TV-14', 'PG-13') AND ta.rating COLLATE utf8mb4_unicode_ci IN ('TV-14', 'PG-13')) THEN 10
                ELSE 0
            END +
            -- Release year proximity (10 points max)
            GREATEST(0, 10 - ABS(nt.release_year - ta.release_year)) +
            -- Country similarity (5 points)
            CASE
                WHEN nt.country COLLATE utf8mb4_unicode_ci = ta.country COLLATE utf8mb4_unicode_ci THEN 5
                WHEN nt.country COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', SUBSTRING_INDEX(ta.country, ',', 1) COLLATE utf8mb4_unicode_ci, '%') THEN 3
                ELSE 0
            END
        ) as total_score
    FROM netflix_titles nt
    CROSS JOIN target_attributes ta
    WHERE nt.title COLLATE utf8mb4_unicode_ci != ta.title COLLATE utf8mb4_unicode_ci
)
SELECT
    title,
    type,
    primary_genre,
    release_year,
    rating,
    total_score,
    ROUND(total_score * 100.0 / 90, 1) as similarity_percentage
FROM recommendations
WHERE total_score > 15  -- Minimum threshold
ORDER BY total_score DESC, release_year DESC
LIMIT 10;

-- ===========================================
-- METHOD 4: Stored Procedure Version
-- ===========================================

DELIMITER //
CREATE PROCEDURE GetRecommendations(IN input_title VARCHAR(500))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SELECT 'Invalid Entry' as error_message;
    END;

    -- Check if title exists
    IF NOT EXISTS(SELECT 1 FROM netflix_titles WHERE title COLLATE utf8mb4_unicode_ci = input_title COLLATE utf8mb4_unicode_ci) THEN
        SELECT 'Invalid Entry' as error_message;
    ELSE
        WITH target_content AS (
            SELECT
                type,
                TRIM(SUBSTRING_INDEX(listed_in, ',', 1)) as primary_genre,
                rating,
                release_year,
                TRIM(SUBSTRING_INDEX(country, ',', 1)) as primary_country
            FROM netflix_titles
            WHERE title COLLATE utf8mb4_unicode_ci = input_title COLLATE utf8mb4_unicode_ci
            LIMIT 1
        )
        SELECT
            nt.title as recommended_title,
            nt.type,
            nt.release_year,
            TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) as genre,
            nt.rating,
            -- Similarity score
            (
                CASE WHEN TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci = tc.primary_genre COLLATE utf8mb4_unicode_ci THEN 40 ELSE 0 END +
                CASE WHEN nt.type COLLATE utf8mb4_unicode_ci = tc.type COLLATE utf8mb4_unicode_ci THEN 30 ELSE 0 END +
                CASE WHEN nt.rating COLLATE utf8mb4_unicode_ci = tc.rating COLLATE utf8mb4_unicode_ci THEN 20 ELSE 0 END +
                GREATEST(0, 10 - ABS(nt.release_year - tc.release_year))
            ) as similarity_score
        FROM netflix_titles nt
        CROSS JOIN target_content tc
        WHERE nt.title COLLATE utf8mb4_unicode_ci != input_title COLLATE utf8mb4_unicode_ci
        AND (
            TRIM(SUBSTRING_INDEX(nt.listed_in, ',', 1)) COLLATE utf8mb4_unicode_ci = tc.primary_genre COLLATE utf8mb4_unicode_ci
            OR nt.type COLLATE utf8mb4_unicode_ci = tc.type COLLATE utf8mb4_unicode_ci
        )
        ORDER BY similarity_score DESC
        LIMIT 10;
    END IF;
END //
DELIMITER ;

-- Usage example: call the stored procedure with different titles
CALL GetRecommendations('Stranger Things');
CALL GetRecommendations('The Irishman');
CALL GetRecommendations('Invalid Title');
