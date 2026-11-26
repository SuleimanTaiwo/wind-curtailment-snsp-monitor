
/* =========================================================
   File:     sql/01_create_clean_tables.sql
   Purpose:  Build the clean shelves for the two EirGrid sources
             - clean.system_data  (one row per quarter-hour, power in MW)
             - clean.dispatch_down_wind  (added in the next step)
   Run:      pgAdmin Query Tool on wind_curtailment_snsp, F5
   Needs:    sql/00_create_schemas.sql run first
   WARNING:  rebuilds the tables and DELETES all their rows.
             After rerunning this file, rerun the load.
   ========================================================= */

BEGIN;   -- 1. All-or-nothing: if anything below fails, the old table stays as it was

-- 2. Start clean so the file can be rerun during development (see WARNING above)
DROP TABLE IF EXISTS clean.system_data;

-- 3. Columns are in the EXACT order of data/processed/system_data_clean.csv,
--    because COPY loads by position, not by name
CREATE TABLE clean.system_data (
    -- 4. Start of the quarter-hour as a wall-clock reading; NOT unique,
    --    because the October clock change repeats an hour
    local_time            timestamp         NOT NULL,

    -- 5. Hours to subtract from local_time to get UTC; Ireland only ever uses 0 or 1
    gmt_offset            smallint          NOT NULL
                          CONSTRAINT gmt_offset_is_0_or_1 CHECK (gmt_offset IN (0, 1)),

    -- 6. Measurements are double precision to match the float64 values Python saved,
    --    so totals in SQL reconcile exactly with Stage 1
    ie_demand             double precision  NOT NULL,
    ni_demand             double precision  NOT NULL,
    ie_wind_availability  double precision  NOT NULL,
    ni_wind_availability  double precision  NOT NULL,
    ie_wind_generation    double precision  NOT NULL,
    ni_wind_generation    double precision  NOT NULL,

    -- 7. SNSP is stored as a fraction (0.6375 = 63.75%), so refuse anything outside 0 to 1
    snsp                  double precision  NOT NULL
                          CONSTRAINT snsp_between_0_and_1 CHECK (snsp BETWEEN 0 AND 1),

    ie_generation         double precision  NOT NULL,
    ni_generation         double precision  NOT NULL,

    -- 8. The barcode: one exact instant, so the database refuses a duplicate quarter-hour
    utc                   timestamptz       PRIMARY KEY,

    -- 9. Which EirGrid file the row came from, for tracing any value back to its source
    source_file           text              NOT NULL
);

-- 10. Write the units and meaning into the database, so pgAdmin and Power BI can show them
COMMENT ON TABLE  clean.system_data                      IS 'EirGrid System Data, one row per quarter-hour, IE and NI side by side (wide format). Loaded from Stage 1 output.';
COMMENT ON COLUMN clean.system_data.local_time           IS 'Start of the quarter-hour, local wall-clock time (not unique at the October clock change)';
COMMENT ON COLUMN clean.system_data.gmt_offset           IS 'Hours ahead of UTC: 0 in winter, 1 in summer';
COMMENT ON COLUMN clean.system_data.ie_demand            IS 'Ireland demand, MW';
COMMENT ON COLUMN clean.system_data.ni_demand            IS 'Northern Ireland demand, MW';
COMMENT ON COLUMN clean.system_data.ie_wind_availability IS 'Ireland wind availability, MW. Not yet reconciled with AV_MWH in the dispatch-down file; do not mix the two';
COMMENT ON COLUMN clean.system_data.ni_wind_availability IS 'Northern Ireland wind availability, MW. Not yet reconciled with AV_MWH in the dispatch-down file; do not mix the two';
COMMENT ON COLUMN clean.system_data.ie_wind_generation   IS 'Ireland wind generation, MW';
COMMENT ON COLUMN clean.system_data.ni_wind_generation   IS 'Northern Ireland wind generation, MW';
COMMENT ON COLUMN clean.system_data.snsp                 IS 'System Non-Synchronous Penetration, all-island, as a fraction 0 to 1';
COMMENT ON COLUMN clean.system_data.ie_generation        IS 'Ireland total generation, MW';
COMMENT ON COLUMN clean.system_data.ni_generation        IS 'Northern Ireland total generation, MW';
COMMENT ON COLUMN clean.system_data.utc                  IS 'Start of the quarter-hour in UTC = local_time minus gmt_offset; the unique key';
COMMENT ON COLUMN clean.system_data.source_file          IS 'Name of the EirGrid workbook the row came from';

COMMIT;  -- 11. Make the whole build permanent