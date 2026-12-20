-- Requires management.sql and database-modes.sql. Policy evaluator only, not a security boundary.
BEGIN;
CREATE TABLE postgres_ms.protocol_permissions (
 engine text NOT NULL CHECK(engine IN ('POSTGRESQL','MSSQL')),
 database_name text NOT NULL,
 principal name NOT NULL,
 protocol text NOT NULL CHECK(protocol IN ('PGWIRE','TDS')),
 allowed boolean NOT NULL DEFAULT false,
 PRIMARY KEY(engine,database_name,principal,protocol)
);
CREATE FUNCTION postgres_ms.protocol_allowed(p_engine text,p_database text,p_principal name,p_protocol text)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
 SELECT EXISTS (
 SELECT 1 FROM postgres_ms.database_mode d
 JOIN postgres_ms.protocol_permissions p USING(engine,database_name)
 JOIN pg_catalog.pg_roles r ON r.rolname=p.principal
 WHERE d.engine=p_engine AND d.database_name=p_database
 AND p.principal=p_principal AND p.protocol=p_protocol AND p.allowed
 AND ((d.compatibility_mode='POSTGRESQL' AND p_protocol='PGWIRE')
 OR (d.compatibility_mode='MSSQL' AND p_protocol='TDS')
 OR (d.compatibility_mode='HYBRID' AND p_protocol IN ('PGWIRE','TDS'))))
$$;
REVOKE ALL ON postgres_ms.protocol_permissions FROM PUBLIC;
REVOKE ALL ON FUNCTION postgres_ms.protocol_allowed(text,text,name,text) FROM PUBLIC;
COMMENT ON FUNCTION postgres_ms.protocol_allowed(text,text,name,text) IS
 'Advisory default-deny evaluator only. No authentication or query hooks installed. Administrative maintenance remains governed by native permissions. Remove stale policies after drop or rename.';
COMMIT;
