-- Drop and recreate with exact CSV column names
DROP TABLE IF EXISTS hyderabad_restaurants;

CREATE TABLE hyderabad_restaurants (
  url             TEXT,
  address         TEXT,
  name            VARCHAR(255),
  online_order    BOOLEAN,
  book_table      BOOLEAN,
  rate            VARCHAR(20),
  votes           INTEGER,
  phone           TEXT,
  location        VARCHAR(200),
  rest_type       VARCHAR(200),
  dish_liked      TEXT,
  cuisines        TEXT,
  approx_cost     INTEGER,
  reviews_list    TEXT,
  menu_item       TEXT,
  listed_in_type  VARCHAR(100),
  listed_in_city  VARCHAR(100)
);

SELECT * FROM hyderabad_restaurants

SELECT
    ROUND(
        AVG(
            NULLIF(SPLIT_PART(rate, '/', 1), '')::NUMERIC
        ),
        2
    ) AS avg_rating
FROM hyderabad_restaurants
WHERE rate NOT IN ('NEW', '-');

ALTER TABLE hyderabad_restaurants
ADD COLUMN rating_num NUMERIC;

UPDATE hyderabad_restaurants
SET rating_num =
    CASE
        WHEN rate IN ('NEW', '-') THEN NULL
        ELSE SPLIT_PART(rate, '/', 1)::NUMERIC
    END;

SELECT
    ROUND(AVG(rating_num), 2) AS avg_rating
FROM hyderabad_restaurants;

--Delivery vs Dine-in: Average Rating & Spread
SELECT
  online_order,
  ROUND(AVG(rating_num), 2)    AS avg_rating,
  ROUND(STDDEV(rating_num), 2) AS stddev_rating,
  COUNT(*)                 AS total_restaurants
FROM hyderabad_restaurants
GROUP BY online_order
ORDER BY online_order DESC

--Cuisine Cost-per-Rating-Point (Overpricing Index)
SELECT
  TRIM(SPLIT_PART(cuisines, ',', 1))         AS primary_cuisine,
  ROUND(AVG(approx_cost), 0)                  AS avg_cost,
  ROUND(AVG(rating_num), 2)                       AS avg_rating,
  ROUND(AVG(approx_cost)/NULLIF(AVG(rating_num),0),0) AS cost_per_rating_point,
  COUNT(*)                                    AS cnt
FROM hyderabad_restaurants
GROUP BY primary_cuisine
HAVING COUNT(*) >= 2
ORDER BY cost_per_rating_point DESC

--Rating Bucket Distribution
SELECT
CASE
WHEN rating_num < 3.0 THEN 'Poor (<3.0)'
WHEN rating_num < 3.5 THEN 'Below Average (3.0-3.49)'
WHEN rating_num < 4.0 THEN 'Average (3.5-3.99)'
WHEN rating_num < 4.5 THEN 'Good (4.0-4.49)'
ELSE 'Excellent (>=4.5)'
END AS rating_bucket,
COUNT(*) AS count,
ROUND(AVG(approx_cost), 0) AS avg_cost,
ROUND(AVG(votes), 0) AS avg_votes
FROM hyderabad_restaurants
GROUP BY rating_bucket
ORDER BY MIN(rating_num)

--Z-Score: High Cost, Low Rating Restaurants
WITH stats AS (
SELECT AVG(approx_cost) AS mean_cost, STDDEV(approx_cost) AS sd_cost,
AVG(rating_num) AS mean_rating, STDDEV(rating_num) AS sd_rating
FROM hyderabad_restaurants
)
SELECT
name, location, approx_cost, rating_num,
ROUND((approx_cost - mean_cost)/sd_cost, 2) AS cost_zscore,
ROUND((rating_num - mean_rating)/sd_rating, 2) AS rating_zscore
FROM hyderabad_restaurants, stats
WHERE (approx_cost - mean_cost)/sd_cost > 1
AND (rating_num - mean_rating)/sd_rating < 0
ORDER BY cost_zscore DESC

--Top 10 Locations by Average Rating
SELECT
location,
COUNT(*) AS total_restaurants,
ROUND(AVG(rating_num), 2) AS avg_rating,
ROUND(STDDEV(rating_num), 2) AS rating_stddev,
ROUND(AVG(approx_cost), 0) AS avg_cost
FROM hyderabad_restaurants
GROUP BY location
HAVING COUNT(*) >= 2
ORDER BY avg_rating DESC
LIMIT 10

--Find All Biryani Specialists
SELECT name, cuisines, rating_num, approx_cost, location
FROM hyderabad_restaurants
WHERE cuisines ILIKE '%biryani%'
ORDER BY rating_num DESC

--ILIKE: North Indian Restaurants by Rating
SELECT name, cuisines, rest_type, rating_num, approx_cost
FROM hyderabad_restaurants
WHERE cuisines ILIKE '%North Indian%'
ORDER BY rating_num DESC

--Price Tier × Online Order: Rating Comparison
SELECT
CASE
WHEN approx_cost <= 300 THEN 'Budget (<=300)'
WHEN approx_cost <= 700 THEN 'Mid-Range (301-700)'
WHEN approx_cost <= 1200 THEN 'Premium (701-1200)'
ELSE 'Luxury (>1200)'
END AS price_tier,
online_order,
COUNT(*) AS count,
ROUND(AVG(rating_num), 2) AS avg_rating,
ROUND(AVG(votes), 0) AS avg_votes
FROM hyderabad_restaurants
GROUP BY price_tier, online_order
ORDER BY MIN(approx_cost), online_order

--STDDEV Outliers: Unusually High/Low Rated Restaurants
WITH stats AS (
SELECT AVG(rating_num) AS mu, STDDEV(rating_num) AS sigma FROM hyderabad_restaurants
)
SELECT
name, rating_num, location, rest_type,
ROUND((rating_num - mu)/sigma, 2) AS z_score,
CASE
WHEN rating_num > mu + 2*sigma THEN 'Top Outlier'
WHEN rating_num < mu - 2*sigma THEN 'Bottom Outlier'
ELSE 'Normal'
END AS outlier_flag
FROM hyderabad_restaurants, stats
WHERE ABS(rating_num - mu) > sigma
ORDER BY z_score DESC
LIMIT 15

--Table Booking vs Walk-in: Does Reservation = Quality?
SELECT
book_table,
ROUND(AVG(rating_num), 2) AS avg_rating,
ROUND(AVG(approx_cost), 0) AS avg_cost,
ROUND(STDDEV(rating_num), 2) AS stddev_rating,
COUNT(*) AS count
FROM hyderabad_restaurants
GROUP BY book_table

--Restaurant Type Performance Scorecard
SELECT
TRIM(SPLIT_PART(rest_type, ',', 1)) AS primary_rest_type,
COUNT(*) AS count,
ROUND(AVG(rating_num), 2) AS avg_rating,
ROUND(AVG(approx_cost), 0) AS avg_cost,
ROUND(AVG(votes), 0) AS avg_votes
FROM hyderabad_restaurants
GROUP BY primary_rest_type
HAVING COUNT(*) >= 2
ORDER BY avg_rating DESC

--High Votes but Low Rating: Suspicious Records
SELECT name, votes, rating_num, location, cuisines
FROM hyderabad_restaurants
WHERE votes > (SELECT AVG(votes) FROM hyderabad_restaurants)
AND rating_num < (SELECT AVG(rating_num) FROM hyderabad_restaurants)
ORDER BY votes DESC

--Phone Number Validation
SELECT
    COUNT(*) FILTER (
        WHERE phone ~ '^\+91\s[6-9][0-9]{9}$'
    ) AS valid_phones,

    COUNT(*) FILTER (
        WHERE phone !~ '^\+91\s[6-9][0-9]{9}$'
    ) AS invalid_phones,

    COUNT(*) AS total
FROM hyderabad_restaurants;

--Cuisine Overpriced Ratio vs Global Benchmark
WITH cuisine_stats AS (
SELECT
TRIM(SPLIT_PART(cuisines, ',', 1)) AS cuisine,
AVG(rating_num) AS avg_rating,
AVG(approx_cost) AS avg_cost
FROM hyderabad_restaurants
GROUP BY cuisine
HAVING COUNT(*) >= 2
),
global AS (
SELECT AVG(avg_cost/NULLIF(avg_rating,0)) AS global_cpr FROM cuisine_stats
)
SELECT
cuisine,
ROUND(avg_rating, 2) AS avg_rating,
ROUND(avg_cost, 0) AS avg_cost,
ROUND(avg_cost/NULLIF(avg_rating,0), 0) AS cost_per_rating,
ROUND((avg_cost/NULLIF(avg_rating,0))/global_cpr, 2) AS overpriced_ratio,
CASE WHEN avg_cost/NULLIF(avg_rating,0) > global_cpr
THEN 'Overpriced' ELSE 'Fair Value' END AS verdict
FROM cuisine_stats, global
ORDER BY overpriced_ratio DESC

--Delivery Penetration & Rating Gap by Location
SELECT
location,
COUNT(*) FILTER (WHERE online_order = 'Yes') AS delivery_count,
COUNT(*) AS total,
ROUND(100.0 * COUNT(*) FILTER (WHERE online_order='Yes') / COUNT(*), 1) AS delivery_pct,
ROUND(AVG(rating_num) FILTER (WHERE online_order='Yes'), 2) AS delivery_avg_rating,
ROUND(AVG(rating_num) FILTER (WHERE online_order='No'), 2) AS dinein_avg_rating
FROM hyderabad_restaurants
GROUP BY location
HAVING COUNT(*) >= 2
ORDER BY delivery_pct desc
limit 10

--ILIKE: Seafood & Coastal Restaurants
SELECT name, cuisines, location, rating_num, approx_cost, listed_in_type
FROM hyderabad_restaurants
WHERE cuisines ILIKE '%seafood%'
OR cuisines ILIKE '%coastal%'
OR dish_liked ILIKE '%fish%'
OR dish_liked ILIKE '%prawn%'
ORDER BY rating_num DESC

--Votes Consistency by Listed-In Type
SELECT
listed_in_type,
COUNT(*) AS count,
ROUND(AVG(votes), 0) AS avg_votes,
ROUND(STDDEV(votes), 0) AS stddev_votes,
MIN(votes) AS min_votes,
MAX(votes) AS max_votes
FROM hyderabad_restaurants
GROUP BY listed_in_type
ORDER BY avg_votes DESC

--Percentile Rank: Best Value-for-Money Restaurants
SELECT
    name,
    rating_num,
    approx_cost,

    ROUND(
        PERCENT_RANK() OVER (ORDER BY rating_num)::NUMERIC,
        2
    ) AS rating_pctile,

    ROUND(
        PERCENT_RANK() OVER (ORDER BY approx_cost)::NUMERIC,
        2
    ) AS cost_pctile,

    ROUND(
        (
            PERCENT_RANK() OVER (ORDER BY rating_num)
            -
            PERCENT_RANK() OVER (ORDER BY approx_cost)
        )::NUMERIC,
        2
    ) AS value_gap

FROM hyderabad_restaurants
ORDER BY value_gap DESC
LIMIT 10;

--Extract Pincode from Address
SELECT
    name,
    SUBSTRING(address FROM '[0-9]{6}') AS pincode,
    location,
    rating_num,
    approx_cost
FROM hyderabad_restaurants
WHERE SUBSTRING(address FROM '[0-9]{6}') IS NOT NULL
ORDER BY rating_num DESC
LIMIT 10;

--Multi-Cuisine Complexity vs Rating
SELECT
name,
LENGTH(cuisines) - LENGTH(REPLACE(cuisines, ',', '')) + 1 AS cuisine_count,
rating_num, approx_cost, online_order
FROM hyderabad_restaurants
ORDER BY cuisine_count DESC, rating_num DESC
LIMIT 15

--Null / Dirty Data Audit
SELECT
COUNT(*) FILTER (WHERE name IS NULL OR TRIM(name) = '') AS null_names,
COUNT(*) FILTER (WHERE rating_num IS NULL) AS null_ratings,
COUNT(*) FILTER (WHERE approx_cost IS NULL OR approx_cost <= 0) AS bad_costs,
COUNT(*) FILTER (WHERE votes <= 0) AS zero_votes,
COUNT(*) FILTER (WHERE location IS NULL OR TRIM(location) = '') AS null_locations,
COUNT(*) AS total_rows
FROM hyderabad_restaurants

--Statistical T-Statistic: Delivery vs Dine-in Quality Gap
WITH groups AS (
SELECT online_order,
AVG(rating_num) AS mean_r,
STDDEV(rating_num) AS sd_r,
COUNT(*) AS n
FROM hyderabad_restaurants GROUP BY online_order
),
yes_g AS (SELECT * FROM groups WHERE online_order = 'Yes'),
no_g AS (SELECT * FROM groups WHERE online_order = 'No')
SELECT
ROUND(yes_g.mean_r, 3) AS delivery_avg,
ROUND(no_g.mean_r, 3) AS dinein_avg,
ROUND(yes_g.mean_r - no_g.mean_r, 3) AS mean_diff,
ROUND(yes_g.sd_r, 3) AS delivery_sd,
ROUND(no_g.sd_r, 3) AS dinein_sd,
ROUND(ABS(yes_g.mean_r - no_g.mean_r) /
SQRT(yes_g.sd_r*yes_g.sd_r/yes_g.n + no_g.sd_r*no_g.sd_r/no_g.n), 3) AS t_statistic
FROM yes_g, no_g

--Best Value Restaurants (High Rating, Low Cost)
SELECT
name, location, rating_num, approx_cost,
ROUND(rating_num / (approx_cost / 100.0), 3) AS value_score,
online_order
FROM hyderabad_restaurants
WHERE rating_num >= 4.0 AND approx_cost <= 500
ORDER BY value_score DESC
LIMIT 10

--ILIKE: Italian vs Mexican Restaurant Comparison
SELECT
CASE
WHEN cuisines ILIKE '%Italian%' AND cuisines ILIKE '%Mexican%' THEN 'Both'
WHEN cuisines ILIKE '%Italian%' THEN 'Italian Only'
WHEN cuisines ILIKE '%Mexican%' THEN 'Mexican Only'
END AS segment,
COUNT(*) AS count,
ROUND(AVG(rating_num), 2) AS avg_rating,
ROUND(AVG(approx_cost), 0) AS avg_cost
FROM hyderabad_restaurants
WHERE cuisines ILIKE '%Italian%' OR cuisines ILIKE '%Mexican%'
GROUP BY segment

--Location × Price Tier Heatmap
SELECT
location,
COUNT(*) FILTER (WHERE approx_cost <= 300) AS budget,
COUNT(*) FILTER (WHERE approx_cost BETWEEN 301 AND 700) AS mid_range,
COUNT(*) FILTER (WHERE approx_cost BETWEEN 701 AND 1200) AS premium,
COUNT(*) FILTER (WHERE approx_cost > 1200) AS luxury,
ROUND(AVG(rating_num), 2) AS avg_rating
FROM hyderabad_restaurants
GROUP BY location
HAVING COUNT(*) >= 2
ORDER BY avg_rating DESC