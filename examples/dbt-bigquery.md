# Example CLAUDE.md — dbt + BigQuery

## Stack
- Transformations: dbt 1.8
- Warehouse: BigQuery
- Orchestrator: Airflow (Cloud Composer)
- Testing: dbt tests + Great Expectations
- SQL linting: sqlfluff (bigquery dialect)
- Python: 3.11 (for Airflow DAGs and scripts)
- CI: GitHub Actions

## Commands
- Install dbt deps: `dbt deps`
- Run all: `dbt run`
- Run model: `dbt run --select model_name`
- Run model + downstream: `dbt run --select model_name+`
- Test all: `dbt test`
- Test model: `dbt test --select model_name`
- Compile: `dbt compile`
- Lint SQL: `sqlfluff lint models/`
- Fix SQL: `sqlfluff fix models/ --force`
- Generate docs: `dbt docs generate && dbt docs serve`
- Full refresh: `dbt run --full-refresh --select model_name` (CAUTION — rebuilds entire table)
- Validate DAGs: `python -c "from airflow.models import DagBag; d=DagBag(); assert not d.import_errors"`

## Architecture
- `models/staging/` — 1:1 with sources, rename to snake_case, cast types
- `models/intermediate/` — Joins, filters, aggregations (one transform per model)
- `models/marts/` — Business-facing, documented, tested
- `models/sources.yml` — Source definitions with freshness
- `macros/` — Reusable SQL macros
- `seeds/` — Static reference data
- `snapshots/` — SCD type 2 tracking
- `tests/` — Custom singular tests
- `dags/` — Airflow DAG definitions

## Conventions
- SQL: lowercase keywords, trailing commas, CTEs over subqueries
- Naming: snake_case, booleans `is_`/`has_`, timestamps `_at`, amounts `_cents`
- Staging: prefix `stg_`, one per source table, no business logic
- Intermediate: prefix `int_`, one transformation per model
- Marts: prefix by domain (`fct_`, `dim_`), must have PK test + docs
- All models partitioned on a date column in BigQuery
- Incremental models: use `_batched` suffix, merge strategy

## Common Workflows
- **Add a new model**: Create SQL in correct layer → add schema.yml with tests (unique + not_null on PK) → `dbt run --select model` → `dbt test --select model`
- **Add a source**: Define in `models/sources.yml` with freshness → create `stg_` model → test
- **Debug a test failure**: `dbt test --select model_name` → read error → check the SQL with `dbt compile --select model_name` → fix → retest
- **Backfill**: `dbt run --full-refresh --select model_name` → rebuild downstream `dbt run --select model_name+`

## Self-Healing Protocol
Pipeline fails → read error → classify (schema/quality/syntax/dep/env) → fix staging first → test → rebuild downstream → max 3 attempts.

## What NOT to Do
- No SELECT * in production models
- No hardcoded dates, project IDs, or dataset names
- No models without tests (minimum: unique + not_null on PK)
- No direct mart-to-source references (always go through staging)
- No float for money (integer cents)
