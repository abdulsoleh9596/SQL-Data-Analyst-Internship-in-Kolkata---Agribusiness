-- ============================================================================
-- WEEK 2: RELATIONAL DATA MODELING & AGRIBUSINESS SQL QUERIES
-- Author: Abdul Soleh
-- ============================================================================

-- 1. Dimension Tables
CREATE TABLE dim_farms (
    farm_id         SERIAL PRIMARY KEY,
    farm_name       VARCHAR(120) NOT NULL,
    district        VARCHAR(80) NOT NULL,
    agro_zone       VARCHAR(60) NOT NULL,
    total_acreage   NUMERIC(10,2) CHECK (total_acreage > 0),
    soil_type       VARCHAR(50)
);

CREATE TABLE dim_crops (
    crop_id         SERIAL PRIMARY KEY,
    crop_name       VARCHAR(80) UNIQUE NOT NULL,
    crop_category   VARCHAR(50) NOT NULL,
    ideal_season    VARCHAR(30) NOT NULL,
    msp_per_tonne   NUMERIC(10,2)
);

-- 2. Fact Tables
CREATE TABLE fact_cultivation_cycles (
    cycle_id         SERIAL PRIMARY KEY,
    farm_id          INT NOT NULL REFERENCES dim_farms(farm_id) ON DELETE RESTRICT,
    crop_id          INT NOT NULL REFERENCES dim_crops(crop_id) ON DELETE RESTRICT,
    crop_year        INT NOT NULL,
    season           VARCHAR(30) NOT NULL,
    planted_acreage  NUMERIC(10,2) NOT NULL CHECK (planted_acreage > 0),
    harvested_tonnes NUMERIC(12,2) CHECK (harvested_tonnes >= 0),
    harvest_date     DATE
);

CREATE TABLE fact_input_expenses (
    expense_id       SERIAL PRIMARY KEY,
    cycle_id         INT NOT NULL REFERENCES fact_cultivation_cycles(cycle_id) ON DELETE CASCADE,
    expense_category VARCHAR(50) NOT NULL,
    expense_date     DATE NOT NULL,
    cost_inr         NUMERIC(12,2) NOT NULL CHECK (cost_inr >= 0)
);

CREATE TABLE fact_market_sales (
    sale_id                 SERIAL PRIMARY KEY,
    cycle_id                INT NOT NULL REFERENCES fact_cultivation_cycles(cycle_id) ON DELETE CASCADE,
    mandi_location          VARCHAR(80) NOT NULL,
    sale_date               DATE NOT NULL,
    quantity_sold_tonnes    NUMERIC(12,2) NOT NULL CHECK (quantity_sold_tonnes > 0),
    selling_price_per_tonne NUMERIC(10,2) NOT NULL CHECK (selling_price_per_tonne > 0)
);

-- Performance Indexes
CREATE INDEX idx_cycles_farm_crop ON fact_cultivation_cycles(farm_id, crop_id, crop_year);
CREATE INDEX idx_expenses_cycle ON fact_input_expenses(cycle_id);
CREATE INDEX idx_sales_cycle ON fact_market_sales(cycle_id);

-- 3. Analytical Query A: Crop-Wise Net Profitability (Fan-Out Safe CTE Pattern)
WITH cycle_costs AS (
    SELECT cycle_id, SUM(cost_inr) AS total_input_cost
    FROM fact_input_expenses
    GROUP BY cycle_id
),
cycle_revenues AS (
    SELECT cycle_id,
           SUM(quantity_sold_tonnes) AS sold_tonnes,
           SUM(quantity_sold_tonnes * selling_price_per_tonne) AS gross_revenue
    FROM fact_market_sales
    GROUP BY cycle_id
)
SELECT 
    c.crop_name,
    c.crop_category,
    COUNT(cc.cycle_id) AS total_cycles,
    ROUND(SUM(cc.planted_acreage), 2) AS total_acres,
    ROUND(SUM(cc.harvested_tonnes), 2) AS total_harvest_tonnes,
    ROUND(COALESCE(SUM(rev.gross_revenue), 0), 2) AS total_revenue_inr,
    ROUND(COALESCE(SUM(cst.total_input_cost), 0), 2) AS total_cost_inr,
    ROUND(COALESCE(SUM(rev.gross_revenue), 0) - COALESCE(SUM(cst.total_input_cost), 0), 2) AS net_profit_inr
FROM fact_cultivation_cycles cc
JOIN dim_crops c ON cc.crop_id = c.crop_id
LEFT JOIN cycle_costs cst ON cc.cycle_id = cst.cycle_id
LEFT JOIN cycle_revenues rev ON cc.cycle_id = rev.cycle_id
GROUP BY c.crop_name, c.crop_category
ORDER BY net_profit_inr DESC;

-- 4. Analytical Query B: District & Soil Yield Ranking
SELECT 
    f.district,
    f.soil_type,
    c.crop_name,
    ROUND(SUM(cc.harvested_tonnes) / NULLIF(SUM(cc.planted_acreage), 0), 3) AS avg_yield_per_acre,
    RANK() OVER (
        PARTITION BY c.crop_name 
        ORDER BY (SUM(cc.harvested_tonnes) / NULLIF(SUM(cc.planted_acreage), 0)) DESC
    ) AS district_yield_rank
FROM fact_cultivation_cycles cc
JOIN dim_farms f ON cc.farm_id = f.farm_id
JOIN dim_crops c ON cc.crop_id = c.crop_id
GROUP BY f.district, f.soil_type, c.crop_name;