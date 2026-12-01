# PharmEasy Region Ranking & Profitability Analysis

**Tools:** SQL (SQLite: CTEs and window functions) · Excel (SUMIFS, VLOOKUP, RANK, conditional formatting) · Power BI (DAX) · Python (pandas, matplotlib)

> Follow-up to my capstone, the [PharmEasy Regional Performance Pipeline](https://github.com/sailajavanapalli-star/Capstone-project_Pharmeasy).
> The capstone explained Guntur's 122.19% sales jump from April to May 2026. This project looks across **all 9 active regions and 6 categories**: how regions rank and grow over time, and where profit margins are weakest.

---

## Business questions
1. Which regions lead sales each month, and does the leaderboard change?
2. How fast is each region growing, and is growth coming from more orders or bigger orders?
3. Which categories drive sales in each region?
4. Which region + category combinations earn the **lowest profit margin**?
5. Is any region dependent on a few very large orders?

## Data
- `orders_clean`: 2,100 cleaned orders, April–June 2026, Rs. 32.65 lakh sales and Rs. 4.92 lakh profit
- `regions_master`: 10 regions (Andhra Pradesh, Telangana, Bengaluru hub). Kurnool has no valid orders, so 9 regions are active.
- Source: the cleaned, validated output of my capstone pipeline. This is the simulated PharmEasy dataset provided for the course.

## Approach
| Step | What I did | Technique |
|---|---|---|
| SQL analysis | 7 queries in `analysis_queries.sql` | CTEs, `RANK`, `DENSE_RANK`, `ROW_NUMBER`, `LAG`, `NTILE`, running totals, share of total |
| Rankings & growth | Monthly region rank, MoM growth, cumulative sales | `RANK`, `LAG`, `SUM() OVER` |
| Growth drivers | Split each month's change into order count vs average order value | `LAG` over region and month |
| Profitability | Margin % for all 54 region + category pairs, split into quartiles | `NTILE(4)` |
| Cross-check | Recomputed the capstone's Guntur figures with the new queries: orders 51 → 77, top-5 order share 38.2% → 27.5%. **Both matched.** | `LAG`, `ROW_NUMBER` |
| Excel | Rebuilt the key tables with formulas and reconciled them with SQL: **8 of 8 checks MATCH** | `SUMIFS`, `VLOOKUP`, `RANK`, `IFERROR`, `SUMPRODUCT`, colour scales |
| Power BI | 3-page interactive dashboard; its totals, region ranks and margin matrix match the SQL results | DAX: `DATEADD`, `RANKX`, `CALCULATE`, `DIVIDE`; Top N filter; conditional formatting |

## Key findings

**1. Hyderabad leads, and its lead is growing.** Hyderabad ranked #1 in all 3 months and brought in 22.9% of all sales (Rs. 7.48 lakh). It grew 16.3% in May and 20.6% in June, while total sales rose 2.9% and then fell 1.2%.

![Sales by region](chart_sales_by_region.png)

**2. Two regions declined in both months.** Warangal fell 22.0% and then 14.8%, slipping from rank 5 to rank 8. Bengaluru fell 15.0% and then 1.5%, but stayed in the top 3. Visakhapatnam was the most volatile: it dropped from rank 4 to 9 in May (−62.5%), then returned to rank 4 in June (+99.1%).

**3. Growth comes mostly from more orders, not bigger ones.** In 11 of 18 month-to-month changes, the change in order count was larger than the change in average order value.

**4. Medical Devices is the largest category.** It made up 31.8% of sales and ranked #1 in 7 of 9 regions. Wellness & Nutrition (24.9% of sales) leads in Guntur and Nellore.

**5. Hyderabad earns below-average margins in every category.** The overall margin is 15.08%. Hyderabad's margin is 14.54%, below average in all 6 categories, and 5 of them fall in the lowest margin quartile. At the overall average margin, Hyderabad would have earned about Rs. 4,000 more profit over the 3 months.

**6. Guntur's growth category has the weakest margin among large pairs.** Guntur + Wellness & Nutrition earned 13.0% margin on Rs. 96.7K of sales (35 orders). In May, when this category drove Guntur's sales jump, its margin was just 11.7%.

![Margin heat map](chart_margin_heatmap.png)

**7. Karimnagar depends on a few large orders.** Its top 5 orders made up 41–54% of its monthly sales, compared with 15–20% in Hyderabad. Losing one or two big customers would hit Karimnagar hard.

**Watch list (small samples):** Karimnagar + Personal Care (11.5% margin, 11 orders) and Tirupati + Lab Tests (11.8%, 9 orders) have the lowest margins, but too few orders to be reliable.

## Power BI dashboard
File: `PharmEasy Regional Pulse Dashboard.pbix`, with 3 pages and Month and region slicers.

| Page | What it shows |
|---|---|
| **Executive Overview** | KPIs (Total Sales, Total Profit, Orders, Margin %), sales by region, monthly sales trend by region |
| **Region Rankings & Growth** | Region rank by month (colour-coded), monthly sales, MoM growth % and running sales per region |
| **Category & Profitability** | Region × category margin matrix (red = lowest margin), the 5 lowest-margin region + category pairs, overall margin |

DAX measures used: Total Sales, Total Profit, Orders, Margin %, MoM Growth %, Running Sales, Region Rank.

**Executive Overview**
![Executive Overview](pbi_page1_overview.png)

**Region Rankings & Growth**
![Region Rankings & Growth](pbi_page2_rankings.png)

**Category & Profitability**
![Category & Profitability](pbi_page3_profitability.png)

## Recommendations
1. **Hyderabad:** review pricing and discounts. It is the largest region, but below the average margin in all 6 categories.
2. **Guntur, Wellness & Nutrition:** check what lowered the margin in May (discounts or product mix) before planning further growth in this category.
3. **Warangal:** find the cause of the two-month decline. Compare order counts and average order value by category.
4. **Karimnagar:** identify its largest repeat customers and protect them, since its top 5 orders drive 41–54% of monthly sales.
5. **Watch list:** re-check the small-sample pairs when July data arrives, before acting on them.

## Limits
- Simulated course data, covering only 3 months (April–June 2026), so trends are short-term.
- `sales_inr` and `profit_inr` are taken as accurate. 94 missing profit values were filled during the capstone cleaning step, using category average margins.
- Margin differences of 1–2 points on fewer than 15 orders may be random variation.

## How to run
```
python run_analysis.py    # runs all 7 queries on pharmeasy.db, saves results in an outputs/ folder
```
Open `pharmeasy_analysis.xlsx` in Excel to see the formula-based tables and the reconciliation sheet.
Open `PharmEasy Regional Pulse Dashboard.pbix` in Power BI Desktop (free). If Power BI asks for the data files, point it to `orders_clean.csv` and `regions_master.csv` in this repo.

## Files
| File | Purpose |
|---|---|
| `analysis_queries.sql` | All 7 SQL queries, with business questions as comments |
| `run_analysis.py` | Runs the queries and saves results as CSV |
| `pharmeasy.db` | SQLite database built by the capstone pipeline |
| `orders_clean.csv`, `regions_master.csv` | The same two tables as CSV, for Excel or Power BI |
| `q1_…` to `q7_…` `.csv` | Query results from my run (7 CSV files) |
| `pharmeasy_analysis.xlsx` | Excel workbook: data with VLOOKUPs, SUMIFS tables, rankings, margin heat map, reconciliation |
| `PharmEasy Regional Pulse Dashboard.pbix` | Power BI dashboard (3 pages) |
| `chart_*.png`, `pbi_page*.png` | Python charts and Power BI page screenshots used in this README |
