# Revenue360 • Power BI Desktop build guide

This is a build specification. Desktop rendering, formula compilation and interaction tests are pending.

## 1   Import the model

Run the setup SQL first. Use Get Data → MySQL → localhost, revenue360 → Import with your own credentials. Load completed_lines as Sales, operating_expenses as Expenses, sales_targets as Targets, and products, customers, stores and promotions as Products, Customers, Stores and Promotions. Import this custom SQL as Claims. It supplies shared dimension keys while retaining only returned lines.

```sql
SELECT r.*, l.order_date,l.store_id,l.customer_id,l.product_id,l.promotion_id,l.channel,
       l.unit_cost*r.returned_quantity*r.recoverable AS recovered_cost
FROM returns r JOIN completed_lines l ON r.order_item_id=l.order_item_id
```

In Power Query use Date for dates and both month keys, whole numbers for IDs and counts, fixed decimal for money and discount rates, text for labels. Keep missing campaign IDs null. Leave automatic time intelligence off. Create these separate calculated tables with New Table.

```dax
Calendar = ADDCOLUMNS(CALENDAR(DATE(2023,1,1),DATE(2026,12,31)),
 "Year", YEAR([Date]), "Quarter", "Q" & QUARTER([Date]),
 "Month", FORMAT([Date],"MMM"), "MonthNo", MONTH([Date]),
 "Period", FORMAT([Date],"yyyy-MM"))

Channels = DISTINCT(Sales[channel])

Metric = DATATABLE("Name",STRING,{{"Revenue"},{"Profit"},{"Units"}})

Bridge = DATATABLE("Step",STRING,"Sequence",INTEGER,{{"Revenue",1},{"COGS",2},{"Expenses",3}})
```

Mark Calendar on Date. Sort Month by MonthNo and Step by Sequence. Create a Year → Quarter → Month hierarchy. Remove inferred relationships. Each link below runs one-to-many, single direction, from the unique dimension to every listed fact.

| Dimension field | Fact fields |
|---|---|
| Calendar.Date | Sales.order_date, Claims.order_date, Targets.month, Expenses.month |
| Stores.store_id | store_id in all four facts |
| Products.product_id | Sales.product_id, Claims.product_id |
| Customers.customer_id | Sales.customer_id, Claims.customer_id |
| Channels.channel | Sales.channel, Claims.channel |
| Promotions.promotion_id | Sales.promotion_id, Claims.promotion_id |

Leave Metric and Bridge disconnected. Use dimension fields in every slicer. No direct links between facts. Use whole months only because budgets use first-of-month keys. Targets are deliberately available only at store and time level. Use the blank campaign member for regular sales. No category or channel operating profit.

## 2   Build four pages

Import Revenue360.json under View → Themes. Use 1600 × 900 pixels, canvas #F2F6F9, Segoe UI, white panels with 8 px corners. Use a navy header at (0,0) sized 1600 × 72, white 22 pt heading at (24,15), page navigator at (710,12) sized 740 × 48 with short tab names Overview, Sales, Profit, Products, and Reset at (1460,12) sized 116 × 48. Use full page titles in text boxes. Keep exactly five KPI cards. Use a bound text box for the dynamic subtitle.

Place dropdowns at y=84, height 60, starting x=24. Use widths 379 for four or 300 for five with 12 px gutters. KPI cards start x=24, y=156, width 300, height 110, step 312. Use 26 pt figures and 12 pt labels. Chart positions below follow list order, in x, y, width, height.

| Slot | X | Y | Width | Height |
|---|---:|---:|---:|---:|
| 1 |24|280|926|286|
| 2 |962|280|614|286|
| 3 |24|578|510|298|
| 4 |546|578|509|298|
| 5 |1067|578|509|298|

Use teal for actuals, navy for comparisons, green and red for signed performance. Show INR with ₹ and M for millions, whole counts with commas, margins and growth with two percent decimals. Set tooltip values to exact INR. Default to descending amounts, ascending time, and expand the date hierarchy through Month. Hide dates without observations.

### 1   Executive Overview

**Cards**  Net Revenue, Gross Profit, Operating Profit, Total Completed Orders, Gross Profit Margin

**Filters**  Year, Quarter, Month, region

1. Line • Calendar hierarchy / Net Revenue and Gross Profit • Compare growth with the profit retained.
2. Bar • Products.category / Net Revenue • Compare merchandise scale on one baseline.
3. Bar • Stores.region / Net Revenue shown as percent of grand total • Reveal concentration.
4. Donut • Channels.channel / Net Revenue • Show the split across three channels.
5. Clustered columns • Calendar.Year / Net Revenue and Revenue Target • Locate annual plan gaps.

### 2   Sales & Regional Performance

**Cards**  Net Revenue, Total Completed Orders, Units Sold, Average Order Value, Target Achievement Percentage

**Filters**  Year, Month, region, store_name, channel

1. Line and clustered columns • Calendar hierarchy / Net Revenue columns and Total Completed Orders line on right axis • Separate basket size from demand.
2. Bar • Stores.region / Net Revenue • Compare territories.
3. Bar • Stores.store_name / Net Revenue, top 10 • Find stores to benchmark.
4. Clustered bar • Stores.region / Net Revenue and Revenue Target • Compare performance against local plans.
5. Stacked columns • Products.category / Net Revenue, Channels.channel legend • Identify category dependence on a channel.

### 3   Profitability & Cost Analysis

**Cards**  Gross Profit, Operating Profit, Gross Profit Margin, Cost of Goods Sold, Operating Expenses

**Filters**  Year, Month, region, store_name

1. Waterfall • Bridge.Step / Bridge Value, sort by sequence with total visible • Explain how costs reduce revenue to operating profit.
2. Line and clustered columns • Calendar hierarchy / Gross Profit columns and Gross Profit Margin line on right axis • Separate scale from efficiency.
3. Donut • Expenses.expense_type / Operating Expenses • Identify the largest overhead.
4. Scatter • Average Discount on X, Gross Profit Margin on Y, Products.product_name as point, Net Revenue as size • Inspect margin outliers.
5. Bar • Stores.store_name / Operating Profit ascending, scroll enabled, red negative bars • Locate loss-making stores.

### 4   Products, Promotions & Returns

**Cards**  Units Sold, Product Return Rate, Total Refunds, Total Discounts, Promotion-Associated Revenue

**Filters**  Year, Month, category, brand, promotion_type

1. Bar • Products.product_name / Net Revenue, top 10 • Identify revenue concentration.
2. Clustered columns • Products.category / Net Revenue and Gross Profit • Compare profit with sales mix.
3. Bar • Products.category / Product Return Rate • Compare unit risk across categories.
4. Donut • Claims.return_reason / Claim Count • Prioritize the most frequent issues.
5. Clustered bar • Promotions.promotion_type / Net Revenue and Gross Profit, exclude blank type • Review campaign economics.


### Interactions and acceptance checks

- Sync Year and Month across the four pages. Keep Quarter local. Use single-select Year for time comparisons, allow clearing it. Use YoY only on contiguous periods in a single year. For 2026 check Jan 1 through Nov 29 against exactly the same 2025 interval. November MoM compares a partial month with all October.
- In Edit interactions choose Filter across shared dimensions. Disable outbound filtering from the expense donut, reason donut and waterfall because they use fact-only or disconnected attributes. Disable product, promotion and channel interactions with budget and overhead visuals. On Sales a channel slicer deliberately blanks achievement and the plan series, leaving channel actuals visible. Include a caption explaining that restriction.
- For Top 10 choose visual filters → name field → Top N → 10 by Net Revenue → Apply. Use Store Ranking or Product Ranking in the tooltip. Use the Target Colour field value on achievement. Apply a negative red and nonnegative green rule to operating profit.
- Use standard visual tooltip wells for Net Revenue, Gross Profit Margin and Dynamic Selected Metric on applicable sales charts. Expose Metric.Name through the Filters pane. For the first chart of each page use title fx → Field value → Dynamic Dashboard Title, retaining the metric names in its legend or axis labels. For each page capture a default bookmark with Data on and Current page off after clearing slicers. Assign Reset to that bookmark. Verify synced slicers clear too.
- Test the following unfiltered figures against Excel Q01, Q05 and Q14. Compare each channel with Q04, regions with Q06, categories with Q11 and Q17, and the 2026 growth card temporarily against Q02. Verify a single store and month against the source. Test reset, navigation, drill, hover, multi-select, blanks and clipping. Save dashboard/Revenue360.pbix and export real screenshots as screenshots/01.png through 04.png. No screenshots were generated here.

## 3   Measure catalogue

Use New measure for each expression. Create 31, then 1–5, 11, 6–10, 12–30 and 32–36. Store measures under Sales. Percentage measures return fractions. Dynamic Selected Metric should use a neutral number format.

### 01   Gross Sales

Measure ticket value before discounts. Add completed line amounts.

```dax
Gross Sales = SUM(Sales[gross])
```

**Functions**  SUM

### 02   Total Discounts

Track markdown cost. Sum the rounded discount on each line.

```dax
Total Discounts = SUM(Sales[discount_amount])
```

**Functions**  SUM

### 03   Sales After Discounts

Measure billed value. Subtract concessions once.

```dax
Sales After Discounts = [Gross Sales] - [Total Discounts]
```

**Functions**  Arithmetic on existing measures

### 04   Total Refunds

Track refunds by original sale date. Add the claims in scope.

```dax
Total Refunds = SUM(Claims[refund_amount])
```

**Functions**  SUM

### 05   Net Revenue

Report retained sales. Deduct refunded money from billed value.

```dax
Net Revenue = [Sales After Discounts] - [Total Refunds]
```

**Functions**  Arithmetic on existing measures

### 06   Gross Profit

Measure merchandise earnings. Subtract adjusted inventory cost.

```dax
Gross Profit = [Net Revenue] - [Cost of Goods Sold]
```

**Functions**  Arithmetic on existing measures

### 07   Gross Profit Margin

Compare profitability across groups. Divide the totals so larger sales have appropriate weight.

```dax
Gross Profit Margin = DIVIDE([Gross Profit], [Net Revenue])
```

**Functions**  DIVIDE

### 08   Operating Expenses

Measure overhead. Sum store-month expense entries once.

```dax
Operating Expenses = SUM(Expenses[amount])
```

**Functions**  SUM

### 09   Operating Profit

Measure store earnings. Hide this amount when shared costs cannot be assigned.

```dax
Operating Profit = IF([Partial Scope] = 0, [Gross Profit] - [Operating Expenses])
```

**Functions**  IF

### 10   Operating Profit Margin

Compare different sized stores. Express earnings as a fraction of sales.

```dax
Operating Profit Margin = DIVIDE([Operating Profit], [Net Revenue])
```

**Functions**  DIVIDE

### 11   Cost of Goods Sold

Value sold goods at historical cost. Reverse only restockable units.

```dax
Cost of Goods Sold = SUMX(Sales, Sales[quantity] * Sales[unit_cost]) - SUM(Claims[recovered_cost])
```

**Functions**  SUM, SUMX

### 12   Total Completed Orders

Count completed baskets. Several lines can share an order.

```dax
Total Completed Orders = DISTINCTCOUNT(Sales[order_id])
```

**Functions**  DISTINCTCOUNT

### 13   Units Sold

Track shipped volume. Include units later returned.

```dax
Units Sold = SUM(Sales[quantity])
```

**Functions**  SUM

### 14   Returned Units

Track reversed volume. Sum units rather than counting claims.

```dax
Returned Units = SUM(Claims[returned_quantity])
```

**Functions**  SUM

### 15   Average Order Value

Estimate retained sales per basket. Use distinct orders.

```dax
Average Order Value = DIVIDE([Net Revenue], [Total Completed Orders])
```

**Functions**  DIVIDE

### 16   Product Return Rate

Measure the share of units sent back. Format the fraction as a percent.

```dax
Product Return Rate = DIVIDE([Returned Units], [Units Sold])
```

**Functions**  DIVIDE

### 17   Revenue Target

Compare eligible sales to plan. Suppress comparisons when filters split a store budget.

```dax
Revenue Target = IF([Partial Scope] = 0, SUM(Targets[revenue_target]))
```

**Functions**  IF, SUM

### 18   Target Achievement Percentage

Track progress. A value of one means the entire target was met.

```dax
Target Achievement Percentage = DIVIDE([Net Revenue], [Revenue Target])
```

**Functions**  DIVIDE

### 19   Target Variance

Show the absolute gap. A positive amount is above plan.

```dax
Target Variance = IF([Partial Scope] = 0, [Net Revenue] - [Revenue Target])
```

**Functions**  IF

### 20   Previous Month Revenue

Look back one month on a monthly axis. Restrict use to a single period.

```dax
Previous Month Revenue = IF(HASONEVALUE('Calendar'[Period]), CALCULATE([Net Revenue], DATEADD('Calendar'[Date], -1, MONTH)))
```

**Functions**  CALCULATE, DATEADD, HASONEVALUE, IF

### 21   Previous Year Revenue

Use the matching prior interval. Cap the 2026 dates at the extract cutoff before shifting a contiguous selection.

```dax
Previous Year Revenue = IF(HASONEVALUE('Calendar'[Year]), CALCULATE([Net Revenue], SAMEPERIODLASTYEAR(FILTER(VALUES('Calendar'[Date]), 'Calendar'[Date] <= DATE(2026,11,29)))))
```

**Functions**  CALCULATE, DATE, FILTER, HASONEVALUE, IF, SAMEPERIODLASTYEAR, VALUES

### 22   MoM Revenue Growth

Measure consecutive changes. Omit months without a baseline or sales.

```dax
MoM Revenue Growth = VAR p = [Previous Month Revenue] RETURN IF(ISBLANK(p) || ISBLANK([Net Revenue]), BLANK(), DIVIDE([Net Revenue] - p, p))
```

**Functions**  BLANK, DIVIDE, IF, ISBLANK

### 23   YoY Revenue Growth

Track comparable growth. Divide the change by previous year sales.

```dax
YoY Revenue Growth = VAR p = [Previous Year Revenue] RETURN IF(ISBLANK(p) || ISBLANK([Net Revenue]), BLANK(), DIVIDE([Net Revenue] - p, p))
```

**Functions**  BLANK, DIVIDE, IF, ISBLANK

### 24   YTD Revenue

Track calendar-year progress. Accumulate from January through the current date.

```dax
YTD Revenue = TOTALYTD([Net Revenue], 'Calendar'[Date])
```

**Functions**  TOTALYTD

### 25   Promotion-Associated Revenue

Measure promoted sales. Intersect an existing campaign selection with assigned IDs.

```dax
Promotion-Associated Revenue = CALCULATE([Net Revenue], KEEPFILTERS(Promotions[promotion_id] <> BLANK()))
```

**Functions**  BLANK, CALCULATE, KEEPFILTERS

### 26   Product Revenue Contribution

Measure a product share. Clear the product name while retaining category and brand.

```dax
Product Revenue Contribution = DIVIDE([Net Revenue], CALCULATE([Net Revenue], ALL(Products[product_name])))
```

**Functions**  ALL, CALCULATE, DIVIDE

### 27   Product Ranking

Order visible products. Keep slicers and share ranks for ties.

```dax
Product Ranking = RANKX(ALLSELECTED(Products[product_name]), [Net Revenue], , DESC, DENSE)
```

**Functions**  ALLSELECTED, RANKX

### 28   Store Ranking

Rank selected stores. Highest revenue receives rank one.

```dax
Store Ranking = RANKX(ALLSELECTED(Stores[store_name]), [Net Revenue], , DESC, DENSE)
```

**Functions**  ALLSELECTED, RANKX

### 29   Dynamic Selected Metric

Offer one optional tooltip metric. Default to revenue for ambiguous choices.

```dax
Dynamic Selected Metric = SWITCH(SELECTEDVALUE(Metric[Name], "Revenue"), "Profit", [Gross Profit], "Units", [Units Sold], [Net Revenue])
```

**Functions**  SELECTEDVALUE, SWITCH

### 30   Dynamic Dashboard Title

Describe active context. Combine region and year with fallback labels.

```dax
Dynamic Dashboard Title = "NovaRetail  /  " & SELECTEDVALUE(Stores[region], "Multiple regions") & "  /  " & SELECTEDVALUE('Calendar'[Year], "Multiple years")
```

**Functions**  SELECTEDVALUE

### 31   Partial Scope

Protect shared budgets. Flag filters that leave only part of a store's business.

```dax
Partial Scope = IF(ISFILTERED(Products) || ISFILTERED(Promotions) || ISFILTERED(Channels) || ISFILTERED(Customers) || ISFILTERED(Sales[discount_rate]) || ISFILTERED(Sales[order_item_id]), 1, 0)
```

**Functions**  IF, ISFILTERED

### 32   Claim Count

Measure reason frequency. Each numeric ID represents one claim.

```dax
Claim Count = COUNT(Claims[return_id])
```

**Functions**  COUNT

### 33   Line Count

Check imported volume. Count completed lines after filters.

```dax
Line Count = COUNTROWS(Sales)
```

**Functions**  COUNTROWS

### 34   Average Discount

Size the discount relative to ticket value. Weight by gross sales.

```dax
Average Discount = DIVIDE([Total Discounts], [Gross Sales])
```

**Functions**  DIVIDE

### 35   Bridge Value

Explain operating profit. The native waterfall adds its own final total.

```dax
Bridge Value = SWITCH(SELECTEDVALUE(Bridge[Step]), "Revenue", [Net Revenue], "COGS", -[Cost of Goods Sold], "Expenses", -[Operating Expenses])
```

**Functions**  SELECTEDVALUE, SWITCH

### 36   Target Colour

Signal plan attainment. Keep unavailable targets neutral.

```dax
Target Colour = IF(ISBLANK([Target Achievement Percentage]), "#16365B", IF([Target Achievement Percentage] >= 1, "#11734B", "#C83A43"))
```

**Functions**  IF, ISBLANK


## 4   Control totals from MySQL and Pandas

| KPI | Expected unfiltered result |
|---|---:|
|Gross sales|3,409,457,077.00|
|Discounts|148,768,635.65|
|Refunds|147,165,262.75|
|Net revenue|3,113,523,178.60|
|Gross profit|932,317,723.60|
|Operating profit|277,001,642.60|
|Gross margin|29.94%|
|Orders|738,550|
|Units sold|2,093,324|
|AOV|4,215.72|
|Target achievement|104.64%|
|COGS|2,181,205,455.00|
|Expenses|655,316,081.00|
|Returned units|100,000|
|Return rate|4.78%|
|Promoted revenue|900,598,971.60|
