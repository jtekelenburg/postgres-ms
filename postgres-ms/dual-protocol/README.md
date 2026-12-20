# Dual protocol profile
Use the pinned Babelfish-compatible engine, not the root PG20 source.
On a fresh dedicated cluster configure:
```ini
port = 5432
listen_addresses = 'localhost'
shared_preload_libraries = 'babelfishpg_tds'
babelfishpg_tds.port = 1433
babelfishpg_tds.listen_addresses = 'localhost'
```
Merge preload settings if needed. Configure protocol-compatible authentication and TLS before remote exposure. Restart, then run as administrator:
```sh
psql -X -v ON_ERROR_STOP=1 -d postgres -f postgres-ms/dual-protocol/bootstrap.sql
```
The bootstrap is intentionally non-idempotent and must not be run on an existing production cluster. If interrupted, inspect partial state before proceeding. Migration mode is fixed after initialization.
## Manual smoke tests
Keep a psql session connected to inventory on 5432:
```sql
CREATE TABLE native_probe(id integer PRIMARY KEY);
INSERT INTO native_probe VALUES (1);
SELECT * FROM native_probe;
```
Concurrently connect a SQL Server client to localhost,1433 as babelfish_user, database master:
```sql
CREATE DATABASE accounting;
GO
USE accounting;
GO
CREATE TABLE dbo.shared_probe(id int PRIMARY KEY);
INSERT INTO dbo.shared_probe VALUES (1);
GO
```
Using an authorized PostgreSQL administrator connected to babelfish_db, verify:
```sql
SELECT * FROM accounting_dbo.shared_probe;
```
These are manual fixtures, not executed tests. Native and TDS databases coexist; native databases are not automatically visible over TDS. Shared access requires grants and compatibility validation. Custom database mode syntax and enforcement are not implemented.
