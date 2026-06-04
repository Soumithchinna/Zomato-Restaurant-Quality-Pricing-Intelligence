# 🍽️ Hyderabad Restaurants — SQL Analysis

> End-to-end data analysis project on Hyderabad restaurant data sourced from Zomato.  
> Covers dataset creation, PostgreSQL setup, and 25 problem-solving SQL queries using AVG/STDDEV, Bucketing, REGEX, ILIKE, and Data Cleaning techniques.

---


---

## 📊 Dataset Overview

| Property | Value |
|---|---|
| **Source** | Zomato Hyderabad (synthetic, modelled on real schema) |
| **Rows** | 100 restaurants |
| **Columns** | 17 |
| **City** | Hyderabad, Telangana, India |
| **Table name** | `hyderabad_restaurants` |

### Columns

| Column | Type | Description |
|---|---|---|
| `url` | TEXT | Zomato URL of the restaurant |
| `address` | TEXT | Full street address with pincode |
| `name` | VARCHAR(255) | Restaurant name |
| `online_order` | BOOLEAN | Accepts online delivery orders |
| `book_table` | BOOLEAN | Accepts table reservations |
| `rate` | VARCHAR(20) | Rating string e.g. `4.5/5` |
| `votes` | INTEGER | Number of votes/reviews |
| `phone` | TEXT | Contact number (`+91 XXXXXXXXXX`) |
| `location` | VARCHAR(200) | Neighbourhood in Hyderabad |
| `rest_type` | VARCHAR(200) | Restaurant type (Casual Dining, Cafe, etc.) |
| `dish_liked` | TEXT | Most liked dishes |
| `cuisines` | TEXT | Cuisine types served |
| `approx_cost` | INTEGER | Approximate cost for two (₹) |
| `reviews_list` | TEXT | Sample customer reviews |
| `menu_item` | TEXT | Key menu items |
| `listed_in_type` | VARCHAR(100) | Listing category (Dine-out, Delivery, etc.) |
| `listed_in_city` | VARCHAR(100) | City (Hyderabad) |
| `rating_num` | NUMERIC | Computed numeric rating (added via ALTER TABLE) |

---

## 🛠️ Setup — PostgreSQL

### 1. Create the database

```sql
CREATE DATABASE hyderabad_restaurants;
\c hyderabad_restaurants
```

### 2. Create the table

```sql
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
```

### 3. Import the CSV — pgAdmin GUI (Right-click Method)

This project uses pgAdmin's built-in **Import/Export Data** wizard to load the CSV. No SQL command needed.

**Step-by-step:**

1. Open **pgAdmin 4** and connect to your PostgreSQL server
2. In the left panel, expand: `Servers → PostgreSQL → Databases → hyderabad_restaurants → Schemas → public → Tables`
3. Right-click on **`hyderabad_restaurants`** table
4. Select **"Import/Export Data..."** from the context menu

   ![Right-click menu showing Import/Export Data option]

5. In the dialog that opens, configure the following:

   | Setting | Value |
   |---|---|
   | **Import/Export** | `Import` |
   | **Filename** | Browse and select `hyderabad_restaurants_zomato.csv` |
   | **Format** | `csv` |
   | **Encoding** | `UTF8` |

6. Click the **Options** tab and set:

   | Option | Value |
   |---|---|
   | **Header** | ✅ ON (first row is column names) |
   | **Delimiter** | `,` (comma) |
   | **Quote** | `"` (double quote) |
   | **Escape** | `"` (double quote) |

7. Click the **Columns** tab — verify all 17 columns are listed and in the correct order:
   `url, address, name, online_order, book_table, rate, votes, phone, location, rest_type, dish_liked, cuisines, approx_cost, reviews_list, menu_item, listed_in_type, listed_in_city`

8. Click **OK** to start the import

9. A progress window will appear. On success you will see:
   ```
   Successfully completed.
   ```

> **Note:** The `rating_num` column is NOT in the CSV — it is computed after import using the `ALTER TABLE` + `UPDATE` step below. Do not include it in the import columns list.

> **Tip:** If you see a **Boolean format error** on `online_order` or `book_table`, it means pgAdmin is reading `Yes`/`No` as text but the column is `BOOLEAN`. To fix this, either change those columns to `VARCHAR` before import, or pre-process the CSV to replace `Yes` → `true` and `No` → `false` before importing.

### 4. Add computed rating column

```sql
ALTER TABLE hyderabad_restaurants
ADD COLUMN rating_num NUMERIC;

UPDATE hyderabad_restaurants
SET rating_num =
  CASE
    WHEN rate IN ('NEW', '-') THEN NULL
    ELSE SPLIT_PART(rate, '/', 1)::NUMERIC
  END;
```

---

## 🔍 Analysis Queries — 25 Problems & Solutions

### Core Analysis

| # | Problem | Key Technique |
|---|---|---|
| Q1 | Delivery vs Dine-in average rating & spread | `AVG`, `STDDEV`, `GROUP BY` |
| Q10 | Does table booking correlate with quality? | `AVG`, `STDDEV`, BOOLEAN grouping |
| Q11 | Restaurant type performance scorecard | `SPLIT_PART`, `TRIM`, `HAVING` |
| Q22 | Is the delivery–dine-in gap statistically significant? | Welch's t-statistic via CTE |
| Q23 | Best value restaurants (high rating, low cost) | Value score formula |

### Overpricing

| # | Problem | Key Technique |
|---|---|---|
| Q2 | Which cuisines are overpriced relative to ratings? | Cost-per-rating-point index |
| Q4 | Which restaurants have high cost but low rating? | Z-score normalization |
| Q14 | Cuisine overpriced ratio vs global benchmark | Nested CTE, ratio comparison |

### Bucketing

| # | Problem | Key Technique |
|---|---|---|
| Q3 | Rating tier distribution with avg cost per tier | `CASE` bucketing |
| Q8 | Price tier × online order rating comparison | Cross-bucket analysis |
| Q18 | Percentile rank: best value-for-money | `PERCENT_RANK()`, `::NUMERIC` cast |
| Q25 | Location × price tier heatmap | Pivot-style `FILTER` counts |

### REGEX

| # | Problem | Key Technique |
|---|---|---|
| Q6 | Find all biryani specialists | `ILIKE '%biryani%'` |
| Q13 | Validate phone number format | `~` operator, `^\\+91\\s[6-9][0-9]{9}$` |
| Q19 | Extract pincode from address string | `SUBSTRING(col FROM '[0-9]{6}')` |

### ILIKE

| # | Problem | Key Technique |
|---|---|---|
| Q7 | North Indian restaurants by rating | `ILIKE '%North Indian%'` |
| Q16 | Seafood & coastal restaurants | Multi-column `ILIKE` with `OR` |
| Q24 | Italian vs Mexican cuisine comparison | `ILIKE` + `CASE` segmentation |

### STDDEV

| # | Problem | Key Technique |
|---|---|---|
| Q9 | Unusually high/low rated restaurants | STDDEV outlier flagging (z-score) |
| Q17 | Vote consistency by listed-in type | Coefficient of variation |

### Location Analysis

| # | Problem | Key Technique |
|---|---|---|
| Q5 | Top 10 locations by average rating | `AVG`, `STDDEV`, `HAVING` |
| Q15 | Delivery penetration & rating gap by location | `FILTER (WHERE online_order = TRUE)` |

### Data Cleaning

| # | Problem | Key Technique |
|---|---|---|
| Q12 | High votes but low rating — suspicious records | Subquery thresholds |
| Q20 | Multi-cuisine complexity vs rating | `LENGTH`, `REPLACE` comma count |
| Q21 | Null / dirty data audit | `FILTER`, `IS NULL`, `TRIM` |

---

## 💡 Key Findings

### 1. Delivery vs Dine-in Quality Gap
Delivery restaurants average **3.86★** vs dine-in **3.81★**.  
Welch's t-statistic = **0.291** (< 2) → the gap is **not statistically significant**.  
Online delivery does not meaningfully reduce restaurant quality.

### 2. Most Overpriced Cuisines

| Cuisine | Avg Cost (₹) | Avg Rating | Cost/Rating | Verdict |
|---|---|---|---|---|
| Biryani | 1160 | 3.34 | 347 | 🔴 Overpriced (1.49x) |
| Cafe | 1080 | 3.46 | 312 | 🔴 Overpriced (1.34x) |
| Seafood | 1140 | 3.88 | 294 | 🔴 Overpriced (1.26x) |
| BBQ | 920 | 4.56 | 202 | 🟢 Fair Value (0.87x) |
| Beverages | 570 | 3.78 | 151 | 🟢 Fair Value (0.65x) |

### 3. Best Value Restaurants
| Restaurant | Location | Rating | Cost (₹) | Value Score |
|---|---|---|---|---|
| Nizam Club Restaurant | Madhapur | 4.7 | 150 | **3.133** |
| EatFit | Begumpet | 4.2 | 150 | 2.800 |
| Hotel Shadab | Somajiguda | 4.5 | 200 | 2.250 |
| The Great Kabab Factory | Financial District | 4.3 | 200 | 2.150 |

### 4. Top Rated Locations
Film Nagar (4.60★), Tolichowki (4.35★), Kukatpally (4.30★)

### 5. Data Quality
All 100 records are clean — zero nulls, zero invalid costs, zero bad phone numbers.

---

## ⚙️ PostgreSQL vs DuckDB — Key Differences

This project was originally prototyped in DuckDB and migrated to PostgreSQL.  
The following syntax changes were applied:

| Feature | DuckDB | PostgreSQL |
|---|---|---|
| Table name | `restaurants` | `hyderabad_restaurants` |
| Rating column | `rating` (inline) | `rating_num` NUMERIC (ALTER TABLE) |
| online_order type | String `'Yes'`/`'No'` | **BOOLEAN** `TRUE`/`FALSE` |
| book_table type | String | **BOOLEAN** `TRUE`/`FALSE` |
| Regex match | `REGEXP_MATCHES(col, '(?i)pat')` | `col ~ 'pattern'` or `ILIKE` |
| Regex extract | `REGEXP_EXTRACT(col, pat)` | `SUBSTRING(col FROM 'pattern')` |
| PERCENT_RANK rounding | `ROUND(PERCENT_RANK()...)` | `ROUND(PERCENT_RANK()::NUMERIC, 2)` |
| T-stat group filter | `WHERE online_order = 'Yes'` | `WHERE online_order = TRUE` |

---

## 📦 Requirements

- PostgreSQL 14+
- psql CLI or pgAdmin 4
- Python 3.x + DuckDB (optional, for prototype)

---

## 📄 Report

A full 16-page PDF report with all 25 queries, results, and insights is available in `/reports/`.

---

## 🗂️ Sample Queries

```sql
-- Overpriced restaurants (Z-score method)
WITH stats AS (
  SELECT AVG(approx_cost)   AS mean_cost, STDDEV(approx_cost) AS sd_cost,
         AVG(rating_num)    AS mean_rating, STDDEV(rating_num) AS sd_rating
  FROM hyderabad_restaurants
)
SELECT name, location, approx_cost, rating_num,
  ROUND((approx_cost - mean_cost)/sd_cost, 2)    AS cost_zscore,
  ROUND((rating_num - mean_rating)/sd_rating, 2) AS rating_zscore
FROM hyderabad_restaurants, stats
WHERE (approx_cost - mean_cost)/sd_cost > 1
  AND (rating_num - mean_rating)/sd_rating < 0
ORDER BY cost_zscore DESC;
```

```sql
-- Best value-for-money restaurants
SELECT name, location, rating_num, approx_cost,
  ROUND(rating_num / (approx_cost / 100.0), 3) AS value_score
FROM hyderabad_restaurants
WHERE rating_num >= 4.0 AND approx_cost <= 500
ORDER BY value_score DESC
LIMIT 10;
```

```sql
-- Phone number validation with REGEX
SELECT
  COUNT(*) FILTER (WHERE phone ~ '^\+91\s[6-9][0-9]{9}$') AS valid_phones,
  COUNT(*) FILTER (WHERE phone !~ '^\+91\s[6-9][0-9]{9}$') AS invalid_phones,
  COUNT(*) AS total
FROM hyderabad_restaurants;
```

---

## 📌 Author

Built with PostgreSQL.  
Dataset modelled on Zomato Hyderabad restaurant listings.
