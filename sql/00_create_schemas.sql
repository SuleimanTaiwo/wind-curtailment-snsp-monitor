
/* =========================================================
   File:     sql/00_create_schemas.sql
   Purpose:  Mark out the warehouse aisles (schemas) for the
             Wind Curtailment & SNSP Monitor database
   Run:      pgAdmin Query Tool on wind_curtailment_snsp, F5
   Order:    run this file FIRST, before 01_create_clean_tables.sql
   Safe:     can be rerun at any time; it never deletes anything
   ========================================================= */

BEGIN;   -- 1. All-or-nothing: both aisles are created, or neither is

-- 2. The clean aisle: typed tables loaded from the Stage 1 clean CSVs
CREATE SCHEMA IF NOT EXISTS clean;

-- 3. The kpi aisle: one view per KPI; the only aisle Power BI may read
CREATE SCHEMA IF NOT EXISTS kpi;

-- 4. Write the purpose of each aisle into the database itself
COMMENT ON SCHEMA clean IS 'Typed tables loaded from the Stage 1 clean CSVs (validated in Python)';
COMMENT ON SCHEMA kpi   IS 'One view per KPI, defined once; the only schema Power BI reads';

COMMIT;  -- 5. Make both aisles permanent