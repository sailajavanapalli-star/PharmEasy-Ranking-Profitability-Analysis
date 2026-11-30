-- =====================================================================
-- PharmEasy Project 2: Region Ranking & Profitability Analysis
-- Database : pharmeasy.db (built by build_db.py in Project 1)
-- Tables   : orders_clean (order_id, order_date, region, category,
--                          sales_inr, profit_inr)
--            regions_master (region)
-- Techniques: CTEs, RANK, DENSE_RANK, ROW_NUMBER, LAG, NTILE,
--             running totals (SUM OVER), share-of-total (SUM OVER PARTITION)
-- Each query starts with "-- name: <name>" so run_analysis.py can
-- run it and save the result as outputs/<name>.csv
-- =====================================================================


-- name: q1_region_rank_by_month
-- Business question: Which regions lead sales each month, and does the
-- leaderboard change from April to June?
WITH monthly AS (
    SELECT
        region,
        substr(order_date, 1, 7)          AS month,
        ROUND(SUM(sales_inr), 2)          AS sales_inr
    FROM orders_clean
    GROUP BY region, substr(order_date, 1, 7)
)
SELECT
    month,
    region,
    sales_inr,
    RANK() OVER (PARTITION BY month ORDER BY sales_inr DESC) AS sales_rank
FROM monthly
ORDER BY month, sales_rank;


-- name: q2_mom_growth_and_running_total
-- Business question: How fast is each region growing month on month,
-- and what is its cumulative sales to date?
WITH monthly AS (
    SELECT
        region,
        substr(order_date, 1, 7)          AS month,
        SUM(sales_inr)                    AS sales_inr
    FROM orders_clean
    GROUP BY region, substr(order_date, 1, 7)
)
SELECT
    region,
    month,
    ROUND(sales_inr, 2)                                              AS sales_inr,
    ROUND(LAG(sales_inr) OVER (PARTITION BY region ORDER BY month), 2) AS prev_month_sales,
    ROUND(100.0 * (sales_inr - LAG(sales_inr) OVER (PARTITION BY region ORDER BY month))
          / LAG(sales_inr) OVER (PARTITION BY region ORDER BY month), 2) AS mom_growth_pct,
    ROUND(SUM(sales_inr) OVER (PARTITION BY region ORDER BY month
          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW), 2)        AS running_total_inr
FROM monthly
ORDER BY region, month;


-- name: q3_volume_vs_value
-- Business question: For every region, did sales change because of
-- MORE ORDERS (volume) or BIGGER ORDERS (average order value, AOV)?
-- Sales = Orders x AOV.
-- Cross-check: Guntur rows should match the capstone storyline
-- (orders 51 -> 77, AOV Rs.1,224.36 -> Rs.1,801.80, Apr -> May).
WITH monthly AS (
    SELECT
        region,
        substr(order_date, 1, 7)                  AS month,
        SUM(sales_inr)                            AS sales_inr,
        COUNT(DISTINCT order_id)                  AS orders
    FROM orders_clean
    GROUP BY region, substr(order_date, 1, 7)
),
with_aov AS (
    SELECT
        region, month, sales_inr, orders,
        sales_inr * 1.0 / orders                  AS aov_inr
    FROM monthly
)
SELECT
    region,
    month,
    ROUND(sales_inr, 2)                                                   AS sales_inr,
    orders,
    ROUND(aov_inr, 2)                                                     AS aov_inr,
    ROUND(100.0 * (orders - LAG(orders) OVER w) / LAG(orders) OVER w, 2)    AS orders_change_pct,
    ROUND(100.0 * (aov_inr - LAG(aov_inr) OVER w) / LAG(aov_inr) OVER w, 2) AS aov_change_pct,
    CASE
        WHEN LAG(orders) OVER w IS NULL THEN 'first month'
        WHEN ABS(1.0 * orders / LAG(orders) OVER w - 1)
           > ABS(aov_inr / LAG(aov_inr) OVER w - 1)  THEN 'volume-driven'
        ELSE 'value-driven'
    END                                                                   AS main_driver
FROM with_aov
WINDOW w AS (PARTITION BY region ORDER BY month)
ORDER BY region, month;


-- name: q4_top_order_concentration
-- Business question: Is any region's monthly sales driven by a few very
-- large orders (bulk purchases)?  Share of sales from its top 5 orders.
-- Cross-check: Guntur should show 38.2% (Apr) and 27.5% (May), as in the
-- capstone storyline.
WITH order_totals AS (
    SELECT
        region,
        substr(order_date, 1, 7)          AS month,
        order_id,
        SUM(sales_inr)                    AS order_sales
    FROM orders_clean
    GROUP BY region, substr(order_date, 1, 7), order_id
),
ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY region, month ORDER BY order_sales DESC) AS order_rank,
        SUM(order_sales) OVER (PARTITION BY region, month)                      AS month_sales
    FROM order_totals
)
SELECT
    region,
    month,
    ROUND(MAX(month_sales), 2)                                             AS month_sales_inr,
    ROUND(SUM(CASE WHEN order_rank <= 5 THEN order_sales END), 2)          AS top5_orders_inr,
    ROUND(100.0 * SUM(CASE WHEN order_rank <= 5 THEN order_sales END)
          / MAX(month_sales), 2)                                           AS top5_share_pct,
    ROUND(MAX(CASE WHEN order_rank = 1 THEN order_sales END), 2)           AS largest_order_inr
FROM ranked
GROUP BY region, month
ORDER BY region, month;


-- name: q5_category_share_by_region
-- Business question: Which categories drive each region's sales, and
-- what are the top 2 categories per region?
WITH cat AS (
    SELECT
        region,
        category,
        SUM(sales_inr)                    AS sales_inr,
        SUM(profit_inr)                   AS profit_inr
    FROM orders_clean
    GROUP BY region, category
)
SELECT
    region,
    category,
    ROUND(sales_inr, 2)                                                       AS sales_inr,
    ROUND(100.0 * sales_inr / SUM(sales_inr) OVER (PARTITION BY region), 2)  AS share_of_region_pct,
    DENSE_RANK() OVER (PARTITION BY region ORDER BY sales_inr DESC)          AS category_rank,
    CASE WHEN DENSE_RANK() OVER (PARTITION BY region ORDER BY sales_inr DESC) <= 2
         THEN 'Top 2' ELSE '' END                                            AS top2_flag
FROM cat
ORDER BY region, category_rank;


-- name: q6_margin_quartiles
-- Business question: Which region + category combinations earn the
-- lowest profit margin?  NTILE(4) splits them into quartiles
-- (1 = highest margin, 4 = lowest margin).
WITH combo AS (
    SELECT
        region,
        category,
        SUM(sales_inr)                    AS sales_inr,
        SUM(profit_inr)                   AS profit_inr
    FROM orders_clean
    GROUP BY region, category
)
SELECT
    region,
    category,
    ROUND(sales_inr, 2)                                       AS sales_inr,
    ROUND(profit_inr, 2)                                      AS profit_inr,
    ROUND(100.0 * profit_inr / sales_inr, 2)                  AS margin_pct,
    NTILE(4) OVER (ORDER BY profit_inr * 1.0 / sales_inr DESC) AS margin_quartile
FROM combo
ORDER BY margin_pct ASC;


-- name: q7_reconciliation_totals
-- Control check: grand totals to match against the Excel pivot table
-- and the Power BI KPI cards.  All three must show the same numbers.
SELECT
    COUNT(*)                          AS rows_in_table,
    COUNT(DISTINCT order_id)          AS distinct_orders,
    COUNT(DISTINCT region)            AS regions_with_orders,
    ROUND(SUM(sales_inr), 2)          AS total_sales_inr,
    ROUND(SUM(profit_inr), 2)         AS total_profit_inr
FROM orders_clean;
