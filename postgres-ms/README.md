# Postgres-MS: MSSQL compatibility profile (0.1.0 development)

Postgres-MS remains an independently maintained PostgreSQL distribution.
This branch uses existing licensed implementations wherever practical.
It does not claim to be Microsoft SQL Server, and it is not a Microsoft
product. The upstream PostgreSQL 20devel source tree at repository root is
unchanged. A separate compatibility profile uses the **matching PostgreSQL
18.4 / Babelfish 6.1.0** engine and extensions. Never load these extensions
into the unmodified PG20 engine: Babelfish requires its server hooks.

## Architecture and reuse

| Requirement | Implementation to reuse | Status in this branch |
|---|---|---|
| T-SQL parser, stored procedures and functions | babelfishpg_tsql (ANTLR) | Pinned upstream source; build/integration pending |
| TDS listener (1433), result tokens, RPC | babelfishpg_tds and server hooks | Pinned upstream source; build/integration pending |
| Native PostgreSQL (5432), storage, WAL, planner | Upstream PostgreSQL / Babelfish engine | PG20 root preserved; PG18 profile pinned |
| SQL logins and encrypted transport | Babelfish TDS + PostgreSQL auth/TLS | Source pinned; secure runtime configuration and login tests pending |
| Active Directory / integrated authentication | Babelfish GSSAPI/Kerberos + AD KDC | Build flag included; ticket/SPN and mapping tests pending |
| SQL Server data types incl. money | babelfishpg_common, babelfishpg_money | Pinned upstream source |
| sys catalogs, transactions and errors | babelfishpg_tsql + engine hooks | Pinned upstream source; semantic validation pending |
| Collations | Babelfish common / ICU | Pinned upstream source; CI/CS, accent and Unicode parity tests pending |
| SSMS, SQLCMD, ODBC, JDBC, SqlClient | Existing TDS client implementations | Smoke script supplied; client matrix not yet run |
| SQL Server Agent | pg_cron background scheduling | Optional source pinned; msdb/sp_add_job compatibility adapter not implemented |
| Linked servers | Babelfish linked-server support + tds_fdw / FreeTDS | Optional tds_fdw source pinned; native dependencies, build switches and tests pending |
| Migration assessment | Babelfish Compass | Optional source pinned; existing assessment engine preferred |
| Fast offline migration inventory | Postgres-MS tools/migration.py | Implemented; local heuristic tests pass |

The exact upstream tag and immutable Git commit for every submodule,
plus the combined source release's SHA-256 and size, are in
[source-lock.json](source-lock.json). The core server/extensions pair was
verified against the upstream tag objects. Optional source pins are not
claims of interoperability with the chosen core release. FreeTDS is an external
dependency (its DB-Library component is LGPL); it is not copied into this
repository. Keep all original license notices in distributions.

Upstream licenses: the Babelfish core and extensions use PostgreSQL / Apache
2.0 terms as specified in their source repositories; pg_cron and tds_fdw use
the PostgreSQL license; Compass uses Apache 2.0. Preserve accompanying notices
and audit third-party runtime dependencies before packaging.

## Fetch and verify

From the repository root:

```sh
git submodule update --init -- postgres-ms/upstream/babelfish-engine postgres-ms/upstream/babelfish-extensions
python3 postgres-ms/tools/source_profile.py verify

# Optional integration sources
git submodule update --init
python3 postgres-ms/tools/source_profile.py verify --all
```

Alternatively download the exact upstream source distribution and verify it
against the release asset digest (the command does not extract or execute it):

```sh
python3 postgres-ms/tools/source_profile.py fetch-bundle ./downloads
```

Inspect the included INSTALLING.md before building the bundle. See
[upstream build documentation](https://babelfishpg.org/docs/installation/compiling-babelfish-from-source/).
Individual source checkouts use the version-specific
[contrib build instructions](https://github.com/babelfish-for-postgresql/babelfish_extensions/blob/462668e806c9d33857cbe749ed185a7be9be42e5/contrib/README.md).

## Build profile (Linux, experimental wrapper)

Install the C/C++ toolchain, Bison, Flex, OpenSSL, Kerberos/GSSAPI, ICU, XML,
OSSP UUID, zlib, readline, Java and CMake development dependencies and the
ANTLR 4.13.2 C++ runtime as instructed in the pinned upstream README.
Ensure its runtime library is discoverable to the linker and dynamic loader.
Use a fresh, user-writable install prefix. Do not install over a system
PostgreSQL or an existing cluster. Then:

```sh
JOBS=4 bash postgres-ms/tools/build-babelfish.sh "$HOME/.local/postgres-ms/6.1.0"
```

The wrapper builds the actual patched PostgreSQL engine and its standard
contrib extensions, then builds and installs the existing Babelfish money,
common, TDS, and T-SQL modules using that engine's pg_config. The wrapper's
syntax and source verification checks are tested; compilation of the external
sources has not yet been run here.

For optional linked servers, follow the pinned upstream instructions to
build tds_fdw against the same pg_config and rebuild the T-SQL extension
with the upstream ENABLE_TDS_LIB flags. FreeTDS development files and
libsybdb are required. Do not assume remote write or distributed transaction
support. For pg_cron, use its pinned documentation and build with the same
pg_config; implement the Agent-semantic adapter separately. Do not expose
scheduling or linked-server creation to unprivileged users by default.

Initialize a **new PG18 cluster** with the installed profile following
the upstream single/multi-database initialization directions. Use TLS with
trusted certificates, restricted interfaces and pg_hba rules appropriate
to the installed TDS authentication mode; do not use trust for remote
clients, hardcode passwords or expose a development listener publicly.
Kerberos requires the correct KDC, service principal, keytab and authorization
mapping. AD authentication is not equivalent to SQL Server domain parity.
No service or database is automatically created by the build script.

## Tests

```sh
sh postgres-ms/ci/check.sh
python3 postgres-ms/tools/migration.py schema.sql
# Run only on a disposable configured compatibility database.
# Use an interactive password prompt or other secure driver credential mechanism;
# consult your sqlcmd edition's TLS flags and validate the server certificate.
sqlcmd -S localhost,1433 -d testdb -U testuser -b -i postgres-ms/tests/tds_smoke.sql
```

The offline inventory reports batches, GO repetition and likely features for
review; it never executes SQL and is not a full parser. Compass is the
preferred deeper compatibility assessment tool. Select a Compass feature
configuration matching the target Babelfish version, rather than treating a
newer analysis report as proof of compatibility.

The TDS smoke test covers SQL Server types, functions, TOP, temporary tables,
identity values and a rollback. It is an unexecuted integration fixture,
not a certification of supported clients.

## PG20 port and release gates

1. Build the upstream-compatible PG18 profile, run the upstream PostgreSQL
   and Babelfish regression suites, and establish the differential baseline.
2. Identify and port server hooks (parser/analyzer, executor, protocol,
   transaction, catalog and security interfaces) to the PG20 branch;
   build the four extensions against the port. Do not replace PG20 files
   with PG18 versions or mix major-version data directories.
3. Compare TDS 7.x packet/token behavior, TLS, login/RPC, cancellation,
   connection pooling and multi-resultsets using FreeTDS and sqlcmd.
4. Test SSMS object explorer, ODBC, JDBC and SqlClient against the same
   workload and actual SQL Server reference instances. Exercise failures and
   least-privilege access.
5. Validate SQL Server transaction semantics, error numbers, system catalog
   visibility, types/precision, collations, functions and stored procedures.
6. Implement msdb/sp_add_job adapters over pg_cron with explicit privilege
   handling, job steps, history, schedules and retry behavior. Validate
   optional linked-server integration and its limitations.
7. Add differential migration tests, configuration/package signing, upgrade
   testing and CI across supported Linux versions. Windows/macOS builds
   require separate native testing; no support is claimed yet.

References: [Babelfish release and asset digests](https://github.com/babelfish-for-postgresql/babelfish-for-postgresql/releases/tag/BABEL_6_1_0__PG_18_4),
[architecture](https://babelfishpg.org/docs/), [MS-TDS specification](https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-tds/),
[pg_cron](https://github.com/citusdata/pg_cron), [tds_fdw](https://github.com/tds-fdw/tds_fdw),
[Compass](https://github.com/babelfish-for-postgresql/babelfish_compass).
