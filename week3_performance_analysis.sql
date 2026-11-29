-- ============================================================================
-- WEEK 3: AGRIBUSINESS OPERATIONAL PERFORMANCE & KPI ANALYSIS
-- Author: Abdul Soleh
-- ============================================================================

-- 1. District & Crop Yield Efficiency, Unit Cost, and Net Margin Attribution
WITH cost_summary AS (
    SELECT cycle_id,
           SUM(cost_inr) AS total_cost,
           SUM(CASE WHEN expense_category = 'Fertilizer' THEN cost_inr ELSE 0 END) AS fertilizer_cost,
           SUM(CASE WHEN expense_category = 'Irrigation' THEN cost_inr ELSE 0 END) AS irrigation_cost
    FROM fact_input_expenses
    GROUP BY cycle_id
),
sales_summary AS (
    SELECT cycle_id,
           SUM(quantity_sold_tonnes * selling_price_per_tonne) / NULLIF(SUM(quantity_sold_tonnes), 0) AS avg_realized_price
    FROM fact_market_sales
    GROUP BY cycle_id
)
SELECT 
    f.district,
    c.crop_name,
    cc.season,
    ROUND(SUM(cc.harvested_tonnes) / NULLIF(SUM(cc.planted_acreage), 0), 2) AS yield_tonnes_per_acre,
    ROUND(SUM(cs.total_cost) / NULLIF(SUM(cc.harvested_tonnes), 0), 0) AS cost_per_tonne_inr,
    ROUND(AVG(ss.avg_realized_price), 0) AS realized_price_per_tonne_inr,
    ROUND(AVG(ss.avg_realized_price) - (SUM(cs.total_cost) / NULLIF(SUM(cc.harvested_tonnes), 0)), 0) AS unit_margin_inr
FROM fact_cultivation_cycles cc
JOIN dim_farms f ON cc.farm_id = f.farm_id
JOIN dim_crops c ON cc.crop_id = c.crop_id
JOIN cost_summary cs ON cc.cycle_id = cs.cycle_id
JOIN sales_summary ss ON cc.cycle_id = ss.cycle_id
WHERE cc.crop_year = 2025
GROUP BY f.district, c.crop_name, cc.season
ORDER BY unit_margin_inr DESC;

-- 2. Longitudinal Year-over-Year (YoY) Yield & Cost Inflation Tracking
WITH annual_metrics AS (
    SELECT 
        c.crop_name,
        cc.season,
        cc.crop_year,
        ROUND(SUM(cc.harvested_tonnes) / NULLIF(SUM(cc.planted_acreage), 0), 2) AS avg_yield,
        ROUND(SUM(ie.cost_inr) / NULLIF(SUM(cc.planted_acreage), 0), 0) AS cost_per_acre
    FROM fact_cultivation_cycles cc
    JOIN dim_crops c ON cc.crop_id = c.crop_id
    JOIN fact_input_expenses ie ON cc.cycle_id = ie.cycle_id
    GROUP BY c.crop_name, cc.season, cc.crop_year
)
SELECT 
    crop_name,
    season,
    crop_year,
    avg_yield,
    LAG(avg_yield) OVER (PARTITION BY crop_name, season ORDER BY crop_year) AS prev_year_yield,
    ROUND(((avg_yield - LAG(avg_yield) OVER (PARTITION BY crop_name, season ORDER BY crop_year)) 
          / NULLIF(LAG(avg_yield) OVER (PARTITION BY crop_name, season ORDER BY crop_year), 0)) * 100, 1) AS yield_yoy_pct,
    cost_per_acre,
    ROUND(((cost_per_acre - LAG(cost_per_acre) OVER (PARTITION BY crop_name, season ORDER BY crop_year)) 
          / NULLIF(LAG(cost_per_acre) OVER (PARTITION BY crop_name, season ORDER BY crop_year), 0)) * 100, 1) AS cost_yoy_pct
FROM annual_metrics
ORDER BY crop_name, season, crop_year;