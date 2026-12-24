USE revenue360;
-- Run in one session. Reuse line economics without modifying the source tables.
DROP TEMPORARY TABLE IF EXISTS sales;
CREATE TEMPORARY TABLE sales AS
SELECT order_id,order_date,DATE_FORMAT(order_date,'%Y-%m') AS ym,store_id,channel,
       product_id,promotion_id,quantity,discount_rate,gross,discount_amount,refund,
       returned,revenue,cogs,revenue-cogs AS profit
FROM line_finance;

-- Result in Excel Q01. Revenue reached INR 3,113.52 million. Only 8.90% remained as operating profit.
-- 01 | How much did completed business earn and ship?
-- Deduct the expense ledger once from total line profit.
SELECT SUM(revenue) revenue,SUM(profit) gross_profit,
       SUM(profit)-(SELECT SUM(amount) FROM operating_expenses) operating_profit,
       COUNT(DISTINCT order_id) orders,SUM(quantity) units,SUM(gross) gross_sales,
       SUM(discount_amount) discounts,SUM(refund) refunds,SUM(cogs) cogs,SUM(returned) returned,
       SUM(CASE WHEN promotion_id IS NOT NULL THEN revenue ELSE 0 END) promoted
FROM sales;

-- Result in Excel Q02. Revenue grew 7.66% through 29 November 2026, while gross profit grew 6.68%.
-- 02 | How did annual sales and gross profit change?
-- Keep reported totals. For 2026 only, use prior Jan 1 through Nov 29 as the denominator.
WITH annual AS (
 SELECT YEAR(order_date) yr,SUM(revenue) revenue,SUM(profit) profit,
 SUM(CASE WHEN DATE_FORMAT(order_date,'%m%d')<='1129' THEN revenue ELSE 0 END) comparable_rev,
 SUM(CASE WHEN DATE_FORMAT(order_date,'%m%d')<='1129' THEN profit ELSE 0 END) comparable_gp
 FROM sales GROUP BY YEAR(order_date)
), base AS (
 SELECT *,CASE WHEN yr=2026 THEN LAG(comparable_rev) OVER(ORDER BY yr) ELSE LAG(revenue) OVER(ORDER BY yr) END prev_rev,
 CASE WHEN yr=2026 THEN LAG(comparable_gp) OVER(ORDER BY yr) ELSE LAG(profit) OVER(ORDER BY yr) END prev_gp FROM annual
)
SELECT yr,revenue,profit,prev_rev,prev_gp,ROUND(100*(revenue/NULLIF(prev_rev,0)-1),3) growth_pct,
 ROUND(100*(profit/NULLIF(prev_gp,0)-1),3) gp_growth_pct FROM base ORDER BY yr;

-- Result in Excel Q03. October 2026 led at INR 125.19 million, up 21.53% month on month.
-- 03 | How do monthly revenue and growth fluctuate?
-- Aggregate to one row per month before looking back one row.
WITH monthly AS (
 SELECT ym,SUM(revenue) revenue,SUM(profit) profit,COUNT(DISTINCT order_id) orders,SUM(quantity) units
 FROM sales GROUP BY ym
)
SELECT *,ROUND(100*(revenue/LAG(revenue) OVER(ORDER BY ym)-1),2) mom_pct FROM monthly ORDER BY ym;

-- Result in Excel Q04. Physical stores supplied 52.61% of revenue. Website returns reached 6.24% versus 3.44% in stores.
-- 04 | Which channel leads sales and gross profit?
-- Use all channels as the share denominator.
SELECT channel,SUM(revenue) revenue,SUM(profit) profit,
 ROUND(100*SUM(revenue)/SUM(SUM(revenue)) OVER(),2) share_pct,
 ROUND(100*SUM(returned)/SUM(quantity),2) return_pct FROM sales GROUP BY channel ORDER BY revenue DESC;

-- Result in Excel Q05. Revenue reached 104.64% of plan, INR 138.00 million above target.
-- 05 | How much of the revenue target was achieved?
-- Combine two scalar aggregates.
SELECT actual,goal,actual-goal variance_inr,ROUND(100*actual/goal,2) achievement_pct
FROM (SELECT SUM(revenue) actual FROM sales) a CROSS JOIN (SELECT SUM(revenue_target) goal FROM sales_targets) b;

-- Result in Excel Q06. West achieved 112.97% of plan and East achieved 88.76%.
-- 06 | Which regions lead and trail revenue?
-- Sum actuals, costs and targets independently by region.
WITH a AS (SELECT region,SUM(revenue) revenue,SUM(profit) profit FROM sales JOIN stores USING(store_id) GROUP BY region),
b AS (SELECT region,SUM(amount) costs FROM operating_expenses JOIN stores USING(store_id) GROUP BY region),
t AS (SELECT region,SUM(revenue_target) goal FROM sales_targets JOIN stores USING(store_id) GROUP BY region)
SELECT region,revenue,profit,costs,profit-costs operating,goal,ROUND(100*revenue/goal,2) achievement_pct
FROM a JOIN b USING(region) JOIN t USING(region) ORDER BY revenue DESC;

-- Result in Excel Q07. Mumbai 088 led revenue at INR 26.39 million and gross profit at INR 7.90 million.
-- 07 | Which ten stores lead on revenue or gross profit?
-- Retain both leaderboards with their respective ranks.
WITH a AS (SELECT store_id,SUM(revenue) revenue,SUM(profit) profit FROM sales GROUP BY store_id),
b AS (SELECT *,RANK() OVER(ORDER BY revenue DESC) rev_rank,DENSE_RANK() OVER(ORDER BY profit DESC) gp_rank FROM a)
SELECT store_name,region,revenue,profit,rev_rank,gp_rank FROM b JOIN stores USING(store_id)
WHERE rev_rank<=10 OR gp_rank<=10 ORDER BY rev_rank;

-- Result in Excel Q08. 3,638 of 8,000 planned store-months missed target. Kolkata 106 missed October 2026 by INR 259,392.55.
-- 08 | Which stores miss their monthly targets?
-- Start at the monthly plan so even a store with no sales would appear.
WITH t AS (SELECT store_id,DATE_FORMAT(month,'%Y-%m') ym,SUM(revenue_target) goal FROM sales_targets GROUP BY store_id,ym),
a AS (SELECT store_id,ym,SUM(revenue) actual FROM sales GROUP BY store_id,ym)
SELECT store_name,ym,goal,COALESCE(actual,0) actual,goal-COALESCE(actual,0) shortfall
FROM t LEFT JOIN a USING(store_id,ym) JOIN stores USING(store_id)
WHERE COALESCE(actual,0)<goal ORDER BY shortfall DESC;

-- Result in Excel Q09. South stores averaged INR 4,269.74 per order versus INR 4,147.01 for the East app.
-- 09 | How does order value vary across regions and channels?
-- Multiple lines belong to a single basket.
SELECT region,channel,COUNT(DISTINCT order_id) orders,ROUND(SUM(revenue)/COUNT(DISTINCT order_id),2) aov
FROM sales JOIN stores USING(store_id) GROUP BY region,channel ORDER BY aov DESC;

-- Result in Excel Q10. Q4 2025 produced INR 325.35 million, the strongest observed quarter.
-- 10 | Which calendar months and quarters generate the most sales?
-- Expand each month into two period types before summing to avoid reopening a temporary table.
WITH m AS (SELECT ym,CONCAT(YEAR(order_date),'-Q',QUARTER(order_date)) qtr,SUM(revenue) rev FROM sales GROUP BY ym,qtr)
SELECT kind,CASE WHEN kind='Month' THEN ym ELSE qtr END period_name,SUM(rev) revenue
FROM m CROSS JOIN (SELECT 'Month' kind UNION ALL SELECT 'Quarter') k GROUP BY kind,period_name ORDER BY kind,revenue DESC;

-- Result in Excel Q11. Electronics earned 13.07% gross margin versus 54.34% in Beauty.
-- 11 | Which categories have the strongest and weakest margins?
-- Weight by net sales rather than averaging line percentages.
SELECT category,SUM(revenue) revenue,SUM(profit) profit,ROUND(100*SUM(profit)/SUM(revenue),2) margin_pct
FROM sales JOIN products USING(product_id) GROUP BY category ORDER BY margin_pct DESC;

-- Result in Excel Q12. Vela Speaker 626 earned 4.28% margin on INR 1.95 million of sales.
-- 12 | Which high-revenue products earn relatively little profit?
-- Inspect the lowest ten margins among the hundred largest sellers by value.
WITH a AS (SELECT product_id,SUM(revenue) revenue,SUM(profit) profit FROM sales GROUP BY product_id ORDER BY revenue DESC LIMIT 100)
SELECT product_name,category,revenue,profit,ROUND(100*profit/revenue,2) margin_pct FROM a JOIN products USING(product_id)
ORDER BY profit/revenue LIMIT 10;

-- Result in Excel Q13. Margins fell from 32.99% without promotions to 10.72% above 20% discount.
-- 13 | How does margin vary with discount depth?
-- Compare realized margin at the four observed discount bands.
SELECT CASE WHEN discount_rate=0 THEN 'None' WHEN discount_rate<=0.10 THEN '1-10%' WHEN discount_rate<=0.20 THEN '11-20%' ELSE 'Over 20%' END band,
SUM(revenue) revenue,SUM(profit) profit,SUM(discount_amount) discount_inr,ROUND(100*SUM(profit)/SUM(revenue),2) margin_pct
FROM sales GROUP BY band ORDER BY MIN(discount_rate);

-- Result in Excel Q14. Payroll cost INR 288.42 million of INR 655.32 million in overhead.
-- 14 | How did operating costs evolve and which cost dominates?
-- Use monthly spend and the full-period total per expense type.
SELECT DATE_FORMAT(month,'%Y-%m') ym,expense_type,SUM(amount) spend,
 SUM(SUM(amount)) OVER(PARTITION BY expense_type) type_total FROM operating_expenses GROUP BY ym,expense_type ORDER BY ym,type_total DESC;

-- Result in Excel Q15. 26 stores lost money. Kolkata 106 had the weakest operating margin at -12.42%.
-- 15 | Which stores lead operating profit or trail on operating margin?
-- Compare stores only after summing each ledger once per store.
WITH a AS (SELECT store_id,SUM(revenue) revenue,SUM(profit) gp FROM sales GROUP BY store_id),
e AS (SELECT store_id,SUM(amount) costs FROM operating_expenses GROUP BY store_id),
b AS (SELECT store_id,revenue,gp,costs,gp-costs op FROM a JOIN e USING(store_id))
SELECT store_name,revenue,gp,costs,op,ROUND(100*op/revenue,2) op_margin_pct,
 ROW_NUMBER() OVER(ORDER BY op DESC) profit_position,RANK() OVER(ORDER BY op/revenue) risk_position
FROM b JOIN stores USING(store_id) ORDER BY op DESC;

-- Result in Excel Q16. Vela Speaker 6 led at INR 3.08 million, only 0.099% of revenue.
-- 16 | Which products contribute most to revenue?
-- Compute shares across the entire portfolio before selecting the leaders in Excel.
WITH a AS (SELECT product_id,SUM(revenue) revenue,SUM(profit) profit,SUM(quantity) units FROM sales GROUP BY product_id)
SELECT product_name,category,brand,units,revenue,profit,ROUND(100*revenue/SUM(revenue) OVER(),5) share_pct
FROM a JOIN products USING(product_id) ORDER BY revenue DESC;

-- Result in Excel Q17. Fashion returned 44,213 of 419,663 units, or 10.54%.
-- 17 | Which categories see the highest unit return rates?
-- Count returned units over shipped units, including multi-unit orders.
SELECT category,SUM(quantity) units,SUM(returned) returned,SUM(refund) refunds,ROUND(100*SUM(returned)/SUM(quantity),3) rate_pct
FROM sales JOIN products USING(product_id) GROUP BY category ORDER BY rate_pct DESC;

-- Result in Excel Q18. Changed Mind produced 31,064 claims and INR 50.92 million in refunds. Poor Fit produced 27,283 claims.
-- 18 | Which reasons account for the most claims and refunds?
-- Each return ID represents one claim.
SELECT return_reason,COUNT(*) claims,SUM(refund_amount) refunds FROM returns GROUP BY return_reason ORDER BY claims DESC;

-- Result in Excel Q19. Loyalty 3606 led revenue at INR 594,547.05. Loyalty 422 led gross profit at INR 161,510.20.
-- 19 | Which campaigns lead by revenue and profit?
-- Rank separately on both measures. Exclude regular sales.
WITH a AS (SELECT promotion_id,SUM(revenue) revenue,SUM(profit) profit FROM sales WHERE promotion_id IS NOT NULL GROUP BY promotion_id)
SELECT promotion_name,promotion_type,revenue,profit,RANK() OVER(ORDER BY revenue DESC) rev_rank,
 RANK() OVER(ORDER BY profit DESC) gp_rank FROM a JOIN promotions USING(promotion_id) ORDER BY revenue DESC;

-- Result in Excel Q20. Electronics clearance lost INR 8.35 million on INR 77.46 million of revenue, a -10.78% margin.
-- 20 | Which category and promotion combinations need investigation?
-- Screen sizeable groups for margins below 15 percent or return rates above 8 percent.
SELECT category,promotion_type,SUM(quantity) units,SUM(revenue) revenue,SUM(profit) profit,
 ROUND(100*SUM(profit)/SUM(revenue),2) margin_pct,ROUND(100*SUM(returned)/SUM(quantity),2) return_pct
FROM sales JOIN promotions USING(promotion_id) JOIN products USING(product_id)
GROUP BY category,promotion_type HAVING units>=1000 AND (margin_pct<15 OR return_pct>8)
ORDER BY margin_pct;
