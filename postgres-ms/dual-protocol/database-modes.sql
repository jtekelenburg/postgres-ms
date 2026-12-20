-- Requires management.sql. Install in babelfish_db as trusted administrator.
BEGIN;
CREATE TABLE postgres_ms.database_modes (
 engine text NOT NULL CHECK (engine IN ('POSTGRESQL','MSSQL')),
 database_name text NOT NULL,
 compatibility_mode text NOT NULL,
 updated_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY (engine,database_name),
 CHECK ((engine='POSTGRESQL' AND compatibility_mode='POSTGRESQL')
 OR (engine='MSSQL' AND compatibility_mode IN ('MSSQL','HYBRID')))
);
CREATE FUNCTION postgres_ms.set_database_mode(p_engine text,p_name text,p_mode text)
RETURNS void LANGUAGE plpgsql SECURITY INVOKER
SET search_path = pg_catalog AS $$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM postgres_ms.list_databases d
 WHERE d.engine=p_engine AND d.database_name=p_name) THEN
 RAISE EXCEPTION 'Unknown database: %/%',p_engine,p_name;
 END IF;
 INSERT INTO postgres_ms.database_modes(engine,database_name,compatibility_mode)
 VALUES(p_engine,p_name,p_mode)
 ON CONFLICT(engine,database_name) DO UPDATE
 SET compatibility_mode=EXCLUDED.compatibility_mode,updated_at=now();
END;
$$;
CREATE VIEW postgres_ms.database_mode AS
SELECT d.engine,d.database_name,
 coalesce(m.compatibility_mode,d.engine) AS compatibility_mode,
 m.updated_at
FROM postgres_ms.list_databases d
LEFT JOIN postgres_ms.database_modes m USING(engine,database_name);
REVOKE ALL ON postgres_ms.database_modes,postgres_ms.database_mode FROM PUBLIC;
REVOKE ALL ON FUNCTION postgres_ms.set_database_mode(text,text,text) FROM PUBLIC;
COMMENT ON TABLE postgres_ms.database_modes IS
 'Administrative intent only; does not enforce protocol access. Remove stale entries after database drops or renames; name reuse can inherit old classification.';
COMMIT;
