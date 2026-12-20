-- Run once with psql -X -v ON_ERROR_STOP=1 -d postgres as cluster administrator.
-- Requires installed matching Babelfish engine/extensions and preloaded babelfishpg_tds.
-- Fresh dedicated cluster only; intentionally fails on existing role/database.
\set ON_ERROR_STOP on
CREATE ROLE babelfish_user LOGIN CREATEDB CREATEROLE INHERIT;
\password babelfish_user
CREATE DATABASE babelfish_db OWNER babelfish_user;
CREATE DATABASE inventory;
\connect babelfish_db
CREATE EXTENSION babelfishpg_tds CASCADE;
GRANT ALL ON SCHEMA sys TO babelfish_user;
ALTER SYSTEM SET babelfishpg_tsql.database_name = 'babelfish_db';
ALTER SYSTEM SET babelfishpg_tsql.migration_mode = 'multi-db';
SELECT pg_reload_conf();
\connect babelfish_db
DO $$
BEGIN
 IF current_setting('babelfishpg_tsql.migration_mode') <> 'multi-db'
 OR current_setting('babelfishpg_tsql.database_name') <> 'babelfish_db' THEN
 RAISE EXCEPTION 'Configuration not yet active; inspect settings before initialization';
 END IF;
END $$;
CALL sys.initialize_babelfish('babelfish_user');
