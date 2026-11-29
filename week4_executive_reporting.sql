-- ============================================================================
-- WEEK 4: EXECUTIVE PORTFOLIO REPORTING & EXPENSE SHARE DECOMPOSITION
-- Author: Abdul Soleh
-- ============================================================================

-- 1. Executive Crop Portfolio Profit Share Rollup
WITH crop_financials AS (
    SELECT 
        c.crop_name,
        SUM(cc.planted_acreage) AS total_acres,
        SUM(ie.total_cost) AS total_cost,
        SUM(ms.total_rev) AS total_revenue
    FROM fact_cultivation_cycles cc
    JOIN dim_crops c ON cc.crop_id = c.crop_id
    JOIN (SELECT cycle_id, SUM(cost_inr) AS total_cost FROM fact_input_expenses GROUP BY cycle_id) ie
      ON cc.cycle_id = ie.cycle_id
    JOIN (SELECT cycle_id, SUM(quantity_sold_tonnes * selling_price_per_tonne) AS total_rev
          FROM fact_market_sales GROUP BY cycle_id) ms
      ON cc.cycle_id = ms.cycle_id
    WHERE cc.crop_year = 2025
    GROUP BY c.crop_name
)
SELECT 
    crop_name,
    total_acres,
    total_cost,
    total_revenue,
    (total_revenue - total_cost) AS net_profit,
    ROUND(((total_revenue - total_cost) / NULLIF(SUM(total_revenue - total_cost) OVER (), 0)) * 100, 1) AS profit_share_pct
FROM crop_financials
ORDER BY net_profit DESC;

-- 2. Input Cost Composition Percentage by District (For Stacked Bar Visualization)
SELECT 
    f.district,
    c.crop_name,
    ROUND(SUM(CASE WHEN ie.expense_category = 'Seeds' THEN ie.cost_inr ELSE 0 END) * 100.0 / NULLIF(SUM(ie.cost_inr), 0), 1) AS seeds_pct,
    ROUND(SUM(CASE WHEN ie.expense_category = 'Fertilizer' THEN ie.cost_inr ELSE 0 END) * 100.0 / NULLIF(SUM(ie.cost_inr), 0), 1) AS fertilizer_pct,
    ROUND(SUM(CASE WHEN ie.expense_category = 'Irrigation' THEN ie.cost_inr ELSE 0 END) * 100.0 / NULLIF(SUM(ie.cost_inr), 0), 1) AS irrigation_pct,
    ROUND(SUM(CASE WHEN ie.expense_category NOT IN ('Seeds', 'Fertilizer', 'Irrigation') THEN ie.cost_inr ELSE 0 END) * 100.0 / NULLIF(SUM(ie.cost_inr), 0), 1) AS labor_other_pct
FROM fact_cultivation_cycles cc
JOIN dim_farms f ON cc.farm_id = f.farm_id
JOIN dim_crops c ON cc.crop_id = c.crop_id
JOIN fact_input_expenses ie ON cc.cycle_id = ie.cycle_id
WHERE cc.crop_year = 2025
GROUP BY f.district, c.crop_name
ORDER BY irrigation_pct DESC;