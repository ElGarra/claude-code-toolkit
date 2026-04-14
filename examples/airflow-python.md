# Example CLAUDE.md — Airflow + Python Pipelines

## Stack
- Orchestrator: Apache Airflow 2.8
- Language: Python 3.11
- Database: PostgreSQL (Airflow metadata) + BigQuery (data warehouse)
- Testing: pytest
- Linting: ruff
- CI: GitHub Actions

## Commands
- Start local: `astro dev start` or `airflow standalone`
- Test DAGs: `pytest tests/`
- Test single: `pytest tests/test_dag_name.py -v`
- Lint: `ruff check .`
- Format: `ruff format .`
- Type check: `mypy dags/ plugins/`
- Validate DAGs: `python -c "from airflow.models import DagBag; d=DagBag(); assert not d.import_errors"`
- List DAGs: `airflow dags list`
- Trigger DAG: `airflow dags trigger dag_id`

## Architecture
- `dags/` — DAG definitions (one file per DAG or domain)
- `dags/common/` — Shared task factories and utilities
- `plugins/` — Custom operators, hooks, sensors
- `include/sql/` — SQL templates used by operators
- `tests/` — DAG validation and unit tests
- `scripts/` — CLI utilities and one-off scripts

## Conventions
- Use TaskFlow API (@task decorator) for Python tasks
- Use typed operators (BigQueryInsertJobOperator, not BashOperator for SQL)
- No top-level imports or heavy code outside DAG context manager
- XCom for small metadata only — never pass DataFrames
- Every DAG: owner, retries (2), retry_delay (5min), timeout
- Catchup explicitly set (default: False)
- Connections and variables via Airflow UI/env, never hardcoded
- Schedule as cron string with comment explaining frequency

## Common Workflows
- **Add a new DAG**: Create file in `dags/` → set default_args → define tasks → set dependencies → add test in `tests/` → validate with DagBag
- **Add a custom operator**: Create in `plugins/operators/` → add test → import in DAG
- **Debug a failed task**: Check task logs in Airflow UI → classify (data/infra/code/timeout) → fix → clear task → rerun
- **Backfill**: `airflow dags backfill dag_id --start-date YYYY-MM-DD --end-date YYYY-MM-DD` (check catchup and idempotency first)

## Self-Healing Protocol
DAG fails → read task logs → classify (data/infra/code/timeout) → fix → clear failed task → re-run → max 3 attempts.

## What NOT to Do
- No heavy processing in DAG files (import time must be fast)
- No hardcoded connection strings or credentials
- No sleeping in tasks (use sensors)
- No DAGs without documentation (docstring = DAG description)
- No unbounded XCom (will fill metadata DB)
