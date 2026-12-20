-- Run in each selected physical database, including babelfish_db if required.
-- Requires pgvector and PostGIS built against the pinned Babelfish engine.
\set ON_ERROR_STOP on
BEGIN;
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS postgis;
COMMIT;
SELECT extname, extversion FROM pg_extension WHERE extname IN ('vector','postgis');
-- Native PGWire support only until TDS type mapping and regression tests pass.
