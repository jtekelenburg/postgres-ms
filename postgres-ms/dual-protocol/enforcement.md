# Runtime enforcement contract
Status: design only; no runtime hooks installed.
Target the pinned Babelfish PG18 engine first.
## Integration points
- PostgreSQL ClientAuthentication_hook: observe authentication outcome; do not query SQL catalogs before transaction initialization.
- Post-authentication startup: resolve authenticated role OID and physical database OID; evaluate policy in a valid transaction before accepting commands.
- Babelfish TDS login: resolve authenticated login and initial logical database using native mappings.
- Babelfish logical database switching: check every USE and initial database selection before changing context.
- Query authorization: check cross-database names, mapped schemas, prepared statements, stored procedures, security-definer functions and indirect access. Native ACL checks remain mandatory.
- Derive protocol from trusted backend connection state, never application_name or user-controlled GUCs.
## Fail closed
Missing policy, catalog errors, invalid mapping and unsupported protocol deny ordinary application access. Preserve a separately configured, audited local maintenance path. Do not enable enforcement until this path is tested.
The current SQL registry lives in babelfish_db and cannot be queried directly from arbitrary physical databases. A shared catalog or trusted synchronized policy cache is required before global enforcement. Use stable object identities with lifecycle cleanup, not names alone.
## Acceptance tests
1. PGWire native database allowed; TDS native database denied.
2. TDS logical MSSQL database allowed; ordinary PGWire access denied.
3. Hybrid grants permit both; native ACL denial still wins.
4. USE, three-part names, prepared statements and indirect schema access cannot bypass denial.
5. Revocation, rename, drop/recreate, role changes and concurrent sessions invalidate cached decisions.
6. Missing policy and unavailable catalog fail closed.
7. Local maintenance access and recovery remain available.
8. Simultaneous PGWire/TDS transactions preserve isolation.
No test above has been executed. Existing protocol-policy.sql is advisory only.
