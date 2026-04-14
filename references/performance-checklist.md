# Performance Checklist

Quick reference for agents reviewing performance. Use alongside `performance-reviewer` and `query-optimizer`.

## Golden Rule
Measure before optimizing. If you can't measure the improvement, don't make the change.

## Backend / API
- N+1 query patterns: use joins, eager loading, or batch queries
- List endpoints: always paginated with LIMIT
- Connection pooling configured for databases
- Heavy computation: async or background job, never in request handler
- Caching: in-memory or Redis for expensive repeated queries
- Compression: gzip/brotli on responses
- p95 response time target: under 200ms for API endpoints

## Database / SQL
- Queries on partitioned tables include partition filter
- No SELECT * in production queries — explicit columns only
- Indexes on columns used in WHERE, JOIN, ORDER BY
- No expensive functions on filtered columns (prevents index usage)
- Type consistency in JOIN conditions (no implicit casts)
- EXPLAIN ANALYZE for slow queries

## Warehouse-Specific

### BigQuery
- Every large table partitioned (usually on date column)
- Clustering on high-cardinality filter/join columns
- Approximate functions for non-exact counts (APPROX_COUNT_DISTINCT)
- Avoid SELECT * (BQ charges by bytes scanned)

### Snowflake
- Clustering keys on large frequently-filtered tables
- Warehouse auto-suspend configured
- Result caching enabled
- Zero-copy cloning for dev/test

### Redshift
- Sort keys on common filter columns
- Distribution keys for join colocation
- Regular VACUUM and ANALYZE
- Spectrum for cold/archive data

### PostgreSQL
- Indexes on filter/join columns
- Partial indexes for selective queries
- VACUUM/ANALYZE maintenance
- Connection pooling (pgbouncer)

## Data Models
- Materialization matches access pattern:
  - Table: frequently queried, stable data
  - View: simple transforms, infrequent access
  - Incremental: large, append-heavy
  - Ephemeral: lightweight CTEs only (complex ephemeral = danger)
- Incremental models scan only the needed window, not the full table
- No model doing more than one transformation (split into intermediate)

## Frontend (when applicable)
- Initial JS bundle under 200KB gzipped
- Images: modern formats (WebP/AVIF), responsive sizing, lazy loading below fold
- Code splitting on routes and heavy features
- No blocking scripts in document head
- Fonts: max 2-3 families, WOFF2, preload critical fonts
- Long tasks (>50ms) broken up to keep main thread responsive

## Anti-Patterns
| Pattern | Impact | Fix |
|---|---|---|
| N+1 queries | Exponential DB load | Joins or batch loading |
| Unbounded queries | Memory exhaustion | Pagination with LIMIT |
| Missing indexes | Slow reads | Index filtered columns |
| Full table scans on partitioned tables | 100x cost | Add partition filter |
| SELECT * | Wasted I/O and bandwidth | Explicit column list |
| Complex ephemeral models | Inlined everywhere, multiplied cost | Materialize as table |
| Incremental that rebuilds everything | No benefit from incremental | Fix the predicate |
