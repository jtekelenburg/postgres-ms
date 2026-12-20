-- Install with psql -X -v ON_ERROR_STOP=1 -d babelfish_db as administrator.
BEGIN;
CREATE SCHEMA postgres_ms;
REVOKE ALL ON SCHEMA postgres_ms FROM PUBLIC;
CREATE VIEW postgres_ms.native_databases AS
SELECT datname::text AS database_name, 'POSTGRESQL'::text AS engine,
       datallowconn AS allows_connections
FROM pg_catalog.pg_database WHERE NOT datistemplate;
CREATE VIEW postgres_ms.mssql_databases AS
SELECT name::text AS database_name, 'MSSQL'::text AS engine
FROM sys.databases;
CREATE VIEW postgres_ms.list_databases AS
SELECT database_name, engine FROM postgres_ms.native_databases
UNION ALL
SELECT database_name, engine FROM postgres_ms.mssql_databases;
CREATE VIEW postgres_ms.active_connections AS
SELECT pid, datname, usename, application_name, client_addr, state, backend_type
FROM pg_catalog.pg_stat_activity;
CREATE VIEW postgres_ms.server_status AS
SELECT version() AS engine_version,
current_setting('port')::integer AS postgres_port,
current_setting('babelfishpg_tds.port', true) AS tds_port,
pg_postmaster_start_time() AS started_at;
REVOKE ALL ON ALL TABLES IN SCHEMA postgres_ms FROM PUBLIC;
COMMIT;
-- Administrator-only inventory by default. Explicitly grant access to trusted operators.
-- Configured ports do not prove listener health. Catalog rows do not enforce protocol access.
