# Revenue360 | Sales, revenue and profitability

**NovaRetail India** • Synthetic omnichannel retail case study • 1 January 2023 – 29 November 2026

NovaRetail exceeded its sales plan by **4.64%**, yet 26 of 200 stores made operating losses. Electronics clearance alone lost **₹83.49 lakh** before overhead. The first decisions are whether to change markdown rules and where to review store costs.

| Net revenue | Gross profit | Operating profit | Completed orders | Unit return rate |
|---:|---:|---:|---:|---:|
| ₹311.35 crore | ₹93.23 crore | ₹27.70 crore | 738,550 | 4.78% |

[Excel results](excel/Revenue360_Business_Analysis.xlsx) · [Executed EDA](notebooks/03_EDA.ipynb) · [20 MySQL queries](sql/business_analysis.sql) · [Power BI build guide](dashboard/DAX_Measures.md) · [Interview preparation](reports/Revenue360_Interview_Preparation.pdf)

## Decision brief

Management needs to distinguish growth from profitability across stores, the website and the mobile app. The analysis measures retained sales, compares store performance to target, locates cost pressure and screens promotions and returns for investigation. Begin with Q20 for the markdown decision and Q15 for the store review.

**Execution status.** Python, Pandas, NumPy, Matplotlib and Seaborn notebooks were run in-process with IPython. MySQL 8.4.13 ran all 20 queries in an isolated batch. The batch used server-side CSV paths, an explicit local view owner and result exports. The supplied interactive setup uses client-side LOCAL and the connected account. The environment blocked live socket connections. All 11 Q01 values and 47 monthly sales and gross profit pairs matched independent Pandas calculations to the paisa. Excel includes cached formulas, two charts and a cost PivotTable. Desktop refresh and Power BI visual tests remain manual.

## Data model

| Extract | Raw | Clean | Grain and purpose |
|---|---:|---:|---|
|customers|200,200|200,000|One registered customer, age, location and segment|
|products|10,010|10,000|One SKU with brand, category and catalogue economics|
|stores|201|200|One selling or fulfilling location with opening date|
|orders|800,800|800,000|One basket, its customer, channel, store, status and date|
|order_items|1,801,800|1,800,000|One basket line with historical prices, costs and discount|
|returns|100,100|100,000|One claim against a unique item line and its recovery status|
|promotions|4,004|4,000|One monthly campaign and contractual discount|
|sales_targets|40,040|40,000|One category plan per active store and month|
|operating_expenses|46,046|46,000|One expense type per active store and month|
| **Total** | **3,003,201** | **3,000,200** | Nine relational tables |
 
```mermaid
erDiagram
    customers ||--o{ orders : places
    stores ||--o{ orders : fulfills
    orders ||--|{ order_items : includes
    products ||--o{ order_items : identifies
    promotions o|--o{ order_items : discounts
    order_items ||--o| returns : receives
    stores ||--o{ operating_expenses : incurs
    stores ||--o{ sales_targets : sets
```

## Workflow and controls

1. **Generate.** Seed 360 creates repeat purchases, regional differences, festival peaks, product-level costs and higher fashion return risk. The footprint grows from 100 to 200 stores in March 2024. All customers belong to the initial registered base. Budgets follow expected demand rather than observed revenue.
2. **Explore.** [Profiling](notebooks/01_data_exploration.ipynb) shows shapes, types, cardinality, memory, labels and distributions. It flags duplicate keys, malformed ages, mixed date formats, text amounts and nulls. All eight foreign key checks passed.
3. **Clean.** [Cleaning](notebooks/02_data_cleaning.ipynb) removes 3,001 exact repeats. It standardizes 300 segment values, 400 channel labels, 800 slash dates, payment capitalization and 100 currency strings. It marks 1,000 cities, 1,200 payment methods and 400 reasons Unknown. It keeps 100 invalid ages blank and 1,222,793 valid unpromoted lines without campaign keys. No missing financial amount was imputed. The notebook checks unique IDs, campaign dates, refund values, store openings and exported file shapes.
4. **Explore business performance.** The EDA notebook calculates time fields, age bands, discounts, sales, cost, margin and operating results. Five plots examine seasonality, category risk, baskets, store profit and discount distributions. March 2024 expansion complicates growth comparisons. The 2026 revenue increase uses ₹885.50 million as its prior-year base.
5. **Query.** [Setup](sql/database_setup.sql) builds nine tables and two views. A session-level sales table reuses line calculations. Store targets and overhead are aggregated before any comparison. Q08 covers all 8,000 planned store-months and lists only the 3,638 misses.
6. **Report.** The Power BI design uses four fact tables. Excel provides the full results and controls. On Overview select a region in B21. Both check cells should read zero. On Index select a question number. Q14 type totals repeat, so sum only Spend.
7. **Decide.** Prioritize the largest problems by financial exposure and test changes before broad adoption.

### Metric policy

Completed order lines only. Gross sales = quantity × unit price. Billed sales deduct rounded line discounts. Net revenue deducts observed refunds. Adjusted COGS = historical unit cost × (shipped units − recoverable units returned). Gross profit subtracts COGS and operating profit further subtracts store overhead. Margin is the ratio of totals. AOV uses distinct completed baskets. Unit return rate divides returned by shipped units. Refunds are attributed to the original sale date. No channel or category operating margin is reported.

## MySQL questions, evidence and decisions

Each Q number refers to the same Excel tab and SQL comment. Amounts are INR. The last column describes proposed tests or decisions.

### Sales and revenue

| Question | Evidence | Why it matters | Suggested action |
|---|---|---|---|
| Q01 · How much did completed business earn and ship? | Revenue reached INR 3,113.52 million. Only 8.90% remained as operating profit. | Revenue alone can hide pressure on earnings. | Review the operating margin alongside revenue every month. |
| Q02 · How did annual sales and gross profit change? | Revenue grew 7.66% through 29 November 2026, while gross profit grew 6.68%. | Merchandise earnings grew more slowly than sales. | Break down the gap by product mix and unit cost before renewing prices. |
| Q03 · How do monthly revenue and growth fluctuate? | October 2026 led at INR 125.19 million, up 21.53% month on month. | Festive demand puts stock availability at risk. | Plan October replenishment early and monitor stockouts weekly. |
| Q04 · Which channel leads sales and gross profit? | Physical stores supplied 52.61% of revenue. Website returns reached 6.24% versus 3.44% in stores. | Online orders lose more units to returns. | Test clearer online descriptions and compare matured return rates. |
| Q05 · How much of the revenue target was achieved? | Revenue reached 104.64% of plan, INR 138.00 million above target. | The overall surplus can hide local shortfalls. | Review plan attainment by store and region before raising targets. |
| Q09 · How does order value vary across regions and channels? | South stores averaged INR 4,269.74 per order versus INR 4,147.01 for the East app. | The extreme basket values differ by only about 3%. | Check traffic and order volume before prioritizing basket expansion. |
| Q10 · Which calendar months and quarters generate the most sales? | Q4 2025 produced INR 325.35 million, the strongest observed quarter. | The final quarter of 2026 is incomplete. | Benchmark festive quarters on matched dates and avoid extrapolating December. |

### Regional and store performance

| Question | Evidence | Why it matters | Suggested action |
|---|---|---|---|
| Q06 · Which regions lead and trail revenue? | West achieved 112.97% of plan and East achieved 88.76%. | East generated just INR 16.25 million in operating profit. | Compare traffic and assortment in similar-age East and West branches. |
| Q07 · Which ten stores lead on revenue or gross profit? | Mumbai 088 led revenue at INR 26.39 million and gross profit at INR 7.90 million. | It offers a benchmark for two performance measures. | Document its category mix and compare it with similar flagship stores. |
| Q08 · Which stores miss their monthly targets? | 3,638 of 8,000 planned store-months missed target. Kolkata 106 missed October 2026 by INR 259,392.55. | A national surplus coexists with frequent local misses. | Separate chronic misses from one-off misses before revising budgets. |
| Q15 · Which stores lead operating profit or trail on operating margin? | 26 stores lost money. Kolkata 106 had the weakest operating margin at -12.42%. | Low volume may fail to cover branch costs. | Review rent, hours and contribution before deciding on any closure. |

### Profitability and expenses

| Question | Evidence | Why it matters | Suggested action |
|---|---|---|---|
| Q11 · Which categories have the strongest and weakest margins? | Electronics earned 13.07% gross margin versus 54.34% in Beauty. | A shift toward electronics can dilute the overall margin. | Set separate category margin floors and monitor unit volume. |
| Q14 · How did operating costs evolve and which cost dominates? | Payroll cost INR 288.42 million of INR 655.32 million in overhead. | Staffing accounts for about 44% of expenditure. | Pilot demand-based shift schedules with service-time safeguards. |

### Products

| Question | Evidence | Why it matters | Suggested action |
|---|---|---|---|
| Q12 · Which high-revenue products earn relatively little profit? | Vela Speaker 626 earned 4.28% margin on INR 1.95 million of sales. | This high-selling item leaves little room for deeper discounts. | Review supplier cost and minimum price for this SKU. |
| Q16 · Which products contribute most to revenue? | Vela Speaker 6 led at INR 3.08 million, only 0.099% of revenue. | Sales are spread across many products. | Use category-level purchasing rules and monitor leading items for stockouts. |

### Promotions and discounts

| Question | Evidence | Why it matters | Suggested action |
|---|---|---|---|
| Q13 · How does margin vary with discount depth? | Margins fell from 32.99% without promotions to 10.72% above 20% discount. | The gap is descriptive and may reflect product selection. | Test smaller discounts on matched items and track gross profit per visitor. |
| Q19 · Which campaigns lead by revenue and profit? | Loyalty 3606 led revenue at INR 594,547.05. Loyalty 422 led gross profit at INR 161,510.20. | The sales leader ranked seventh on profit. | Compare audience size, incremental margin and campaign costs before scaling. |
| Q20 · Which category and promotion combinations need investigation? | Electronics clearance lost INR 8.35 million on INR 77.46 million of revenue, a -10.78% margin. | The loss appears before overhead. Clearance may still avoid write-offs. | Require margin review and compare with holding costs and likely salvage value. |

### Returns and refunds

| Question | Evidence | Why it matters | Suggested action |
|---|---|---|---|
| Q17 · Which categories see the highest unit return rates? | Fashion returned 44,213 of 419,663 units, or 10.54%. | This category accounted for over two fifths of returned units. | Pilot size guidance and compare 15-day returns for matched styles. |
| Q18 · Which reasons account for the most claims and refunds? | Changed Mind produced 31,064 claims and INR 50.92 million in refunds. Poor Fit produced 27,283 claims. | Frequency and cash exposure both matter. | Survey changed-mind customers and test fit guidance separately. |

## Power BI implementation plan

Power BI Desktop was unavailable. No PBIX or screenshots are included. Use the [36 measures and detailed configuration](dashboard/DAX_Measures.md) with the [theme](dashboard/Revenue360.json). Sales and Claims share Calendar, Stores, Products, Customers, Promotions and Channels. Expenses and Targets use only Calendar and Stores. Single-direction relationships prevent totals from multiplying. Net Revenue accounts for refunds, SUMX uses historical cost, DIVIDE protects ratios, RANKX ranks visible stores and the prior-year measure caps the 2026 interval.

### 1 · Executive Overview

How much did completed business earn and ship? Revenue reached INR 3,113.52 million. Only 8.90% remained as operating profit. Review the operating margin alongside revenue every month.

**Cards** — Net Revenue, Gross Profit, Operating Profit, Total Completed Orders, Gross Profit Margin.

**Visuals** — Calendar hierarchy / Net Revenue and Gross Profit, Products.category / Net Revenue, Stores.region / Net Revenue shown as percent of grand total, Channels.channel / Net Revenue, Calendar.Year / Net Revenue and Revenue Target.

After Desktop testing, save the real capture at `dashboard/screenshots/01.png`.

<!-- ![Executive Overview](dashboard/screenshots/01.png) -->

### 2 · Sales & Regional Performance

Which regions lead and trail revenue? West achieved 112.97% of plan and East achieved 88.76%. Compare traffic and assortment in similar-age East and West branches.

**Cards** — Net Revenue, Total Completed Orders, Units Sold, Average Order Value, Target Achievement Percentage.

**Visuals** — Calendar hierarchy / Net Revenue columns and Total Completed Orders line on right axis, Stores.region / Net Revenue, Stores.store_name / Net Revenue, top 10, Stores.region / Net Revenue and Revenue Target, Products.category / Net Revenue, Channels.channel legend.

After Desktop testing, save the real capture at `dashboard/screenshots/02.png`.

<!-- ![Sales & Regional Performance](dashboard/screenshots/02.png) -->

### 3 · Profitability & Cost Analysis

Which stores lead operating profit or trail on operating margin? 26 stores lost money. Kolkata 106 had the weakest operating margin at -12.42%. Review rent, hours and contribution before deciding on any closure.

**Cards** — Gross Profit, Operating Profit, Gross Profit Margin, Cost of Goods Sold, Operating Expenses.

**Visuals** — Bridge.Step / Bridge Value, sort by sequence with total visible, Calendar hierarchy / Gross Profit columns and Gross Profit Margin line on right axis, Expenses.expense_type / Operating Expenses, Average Discount on X, Gross Profit Margin on Y, Products.product_name as point, Net Revenue as size, Stores.store_name / Operating Profit ascending, scroll enabled, red negative bars.

After Desktop testing, save the real capture at `dashboard/screenshots/03.png`.

<!-- ![Profitability & Cost Analysis](dashboard/screenshots/03.png) -->

### 4 · Products, Promotions & Returns

Which category and promotion combinations need investigation? Electronics clearance lost INR 8.35 million on INR 77.46 million of revenue, a -10.78% margin. Require margin review and compare with holding costs and likely salvage value.

**Cards** — Units Sold, Product Return Rate, Total Refunds, Total Discounts, Promotion-Associated Revenue.

**Visuals** — Products.product_name / Net Revenue, top 10, Products.category / Net Revenue and Gross Profit, Products.category / Product Return Rate, Claims.return_reason / Claim Count, Promotions.promotion_type / Net Revenue and Gross Profit, exclude blank type.

After Desktop testing, save the real capture at `dashboard/screenshots/04.png`.

<!-- ![Products, Promotions & Returns](dashboard/screenshots/04.png) -->


## Reproduce on Windows

Use a fresh folder for a complete regeneration. The bundled CSVs are ready for immediate analysis. Python 3.12 and MySQL 8.4 are the tested versions.

```powershell
py -3.12 -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements.txt
.venv\Scripts\python.exe -m ipykernel install --user --name revenue360 --display-name Revenue360
# Only for a fresh project with no raw CSVs
.venv\Scripts\python.exe generate_data.py
.venv\Scripts\python.exe -m jupyterlab
```

Run 01, 02 and 03 in order using Revenue360. Close each kernel before opening the next on a low-memory laptop. The generator refuses to replace existing raw extracts. Keep original CSV line endings. For a fresh local database, use a trusted MySQL instance with LOCAL file loading permitted. From the project root start the command-line client and enter your password when prompted.

```powershell
mysql --local-infile=1 -u your_user -p
```

```sql
SOURCE sql/database_setup.sql
USE revenue360;
SOURCE sql/business_analysis.sql
```

Setup expects a new database. If revenue360 already exists, check its contents and choose a fresh instance before running setup. Inspect the nine row counts. Run the entire analysis in one session. The Q sheets are a snapshot. For changed data, replace their result rows, extend formula and chart ranges if needed and refresh the cost pivot. Build and test the report in Desktop using the linked guide, save Revenue360.pbix, capture each page, then remove the HTML comment markers around the image links.

## Repository map

| Path | Contents |
|---|---|
| Root | README, requirements, generator and Git exclusions |
| data/raw and data/cleaned | Nine CSVs each, excluded from Git to keep the repository small |
| notebooks | Three executed notebooks |
| sql | Setup and analysis |
| dashboard | Measures, layout, theme and empty screenshots folder |
| excel | Business analysis workbook |
| reports | Interview preparation PDF |

## Scope and limitations

All observations concern generated data. The catalogue uses five stylized product families. Pattern strength reflects generator assumptions. Expansion influences annual growth. November 2026 stops on the 29th and recent orders have less time to return. Final-period expenses and plans use the full monthly model. Campaign results exclude marketing attribution, control groups and incremental lift. The 15% margin and 8% return screens are investigation thresholds. Proposed actions have no measured impact yet.
