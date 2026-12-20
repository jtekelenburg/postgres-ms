# Critical release requirements: vector and GIS
Reuse pgvector and PostGIS; build against the pinned Babelfish engine. Versions must be pinned after compatibility validation. Install per physical database using vector-gis.sql.
## Critical vector scope
Dense, sparse, half precision and binary vectors; HNSW and IVFFlat; cosine, Euclidean and inner product. TDS compatibility targets: VECTOR type, VECTOR_DISTANCE, VECTOR_SEARCH, metadata, parameter binding and result serialization. Verify SQL Server version-specific semantics; do not assume equivalent syntax or distance conventions.
## Critical GIS scope
Geometry and geography, SRIDs, coordinate transforms, spatial indexes, distance, intersection, 2D/3D. TDS compatibility targets: spatial constructors, instance methods, serialization and driver metadata. Verify geography units, axis order, invalid geometry behavior and SQL Server binary formats.
## Additional dependencies
PostGIS uses GEOS, PROJ and optionally GDAL for raster. Consider pgRouting and mobility extensions after core validation.
## Release gates
Build both extensions against the same pinned engine; native PGWire regression tests; TDS parser/type/metadata tests; spatial and vector differential tests against supported SQL Server versions; simultaneous transactions and index maintenance; backup/restore and upgrades.
Status: provisioning SQL committed, no dependency builds or runtime tests executed. TDS compatibility is planned, not implemented. No claim of binary compatibility.
