-- ============================================================================
-- WEEK 1: AGRICULTURAL DATA ACQUISITION, PROFILING & CLEANING
-- Dataset: District-wise, Season-wise Crop Productions Statistics (data.gov.in)
-- Author: Abdul Soleh
-- ============================================================================

-- 1. Create Bronze Staging Table (Schema-on-Read using VARCHAR)
DROP TABLE IF EXISTS stg_crop_production_raw;
CREATE TABLE stg_crop_production_raw (
    raw_row_id      SERIAL PRIMARY KEY,
    state_name      VARCHAR(100),
    district_name   VARCHAR(100),
    crop_year       VARCHAR(20),
    season          VARCHAR(50),
    crop            VARCHAR(100),
    area_raw        VARCHAR(30),
    production_raw  VARCHAR(30),
    ingested_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Bulk Data Ingestion Command (PostgreSQL)
-- COPY stg_crop_production_raw (state_name, district_name, crop_year, season, crop, area_raw, production_raw)
-- FROM '/path/to/india_crop_production.csv'
-- WITH (FORMAT CSV, HEADER TRUE, NULL 'NA', ENCODING 'UTF8');

-- 3. Data Quality Audit Query (Missing Values, Non-Numeric & Zero-Area Check)
SELECT 
    COUNT(*) AS total_rows,
    SUM(CASE WHEN production_raw IS NULL OR TRIM(production_raw) IN ('', 'NA', '-') THEN 1 ELSE 0 END) AS missing_production,
    SUM(CASE WHEN area_raw IS NULL OR TRIM(area_raw) IN ('', 'NA', '-') THEN 1 ELSE 0 END) AS missing_area,
    SUM(CASE WHEN area_raw ~ '^[0-9.]+$' AND CAST(area_raw AS NUMERIC) = 0 THEN 1 ELSE 0 END) AS zero_area_records
FROM stg_crop_production_raw;

-- 4. Deduplication, Standardization & Silver Analytical Table Creation
DROP TABLE IF EXISTS clean_crop_production;
CREATE TABLE clean_crop_production AS
WITH standardized AS (
    SELECT 
        INITCAP(TRIM(state_name)) AS state_name,
        CASE 
            WHEN UPPER(TRIM(district_name)) = 'BURDWAN' THEN 'Purba Bardhaman'
            WHEN UPPER(TRIM(district_name)) = '24 PARAGANAS NORTH' THEN 'North 24 Parganas'
            WHEN UPPER(TRIM(district_name)) = '24 PARAGANAS SOUTH' THEN 'South 24 Parganas'
            ELSE INITCAP(TRIM(district_name))
        END AS district_name,
        CAST(LEFT(TRIM(crop_year), 4) AS INTEGER) AS crop_year,
        INITCAP(TRIM(season)) AS season,
        INITCAP(TRIM(crop)) AS crop_name,
        CASE WHEN area_raw ~ '^[0-9]+(\.[0-9]+)?$' THEN CAST(area_raw AS NUMERIC(12,2)) ELSE NULL END AS area_hectares,
        CASE WHEN production_raw ~ '^[0-9]+(\.[0-9]+)?$' THEN CAST(production_raw AS NUMERIC(14,2)) ELSE NULL END AS production_raw_num,
        ROW_NUMBER() OVER (
            PARTITION BY UPPER(TRIM(state_name)), UPPER(TRIM(district_name)), 
                         LEFT(TRIM(crop_year), 4), UPPER(TRIM(season)), UPPER(TRIM(crop))
            ORDER BY CASE WHEN production_raw ~ '^[0-9.]+$' THEN 0 ELSE 1 END, raw_row_id DESC
        ) AS rn
    FROM stg_crop_production_raw
    WHERE area_raw ~ '^[0-9]+(\.[0-9]+)?$' AND CAST(area_raw AS NUMERIC) > 0
)
SELECT 
    state_name,
    district_name,
    crop_year,
    season,
    crop_name,
    area_hectares,
    CASE 
        WHEN UPPER(crop_name) = 'COCONUT' THEN ROUND((production_raw_num * 0.0012), 2)
        ELSE production_raw_num 
    END AS production_tonnes,
    ROUND(
        (CASE WHEN UPPER(crop_name) = 'COCONUT' THEN (production_raw_num * 0.0012) ELSE production_raw_num END)
        / NULLIF(area_hectares, 0), 3
    ) AS yield_tonnes_per_ha
FROM standardized
WHERE rn = 1 AND production_raw_num IS NOT NULL;