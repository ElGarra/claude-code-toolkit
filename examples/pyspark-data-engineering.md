# Example CLAUDE.md — PySpark Data Engineering

## Stack
- Language: Python 3.11
- Processing: PySpark 3.5 (Spark 3.5)
- Storage: Delta Lake on S3/GCS/ADLS
- Orchestrator: Airflow 2.8 (or Dagster)
- Metadata: Unity Catalog / Hive Metastore
- Testing: pytest + chispa (DataFrame assertions)
- Linting: ruff
- CI: GitHub Actions + Databricks Workflows (or EMR/Dataproc)

## Commands
- Install: `pip install -e ".[dev]"`
- Test: `pytest tests/`
- Test (single): `pytest tests/test_transforms.py -v`
- Lint: `ruff check .`
- Format: `ruff format .`
- Type check: `mypy src/`
- Local Spark: `python -m src.jobs.job_name` (uses local SparkSession)
- Submit to cluster: `spark-submit --master yarn src/jobs/job_name.py`
- Databricks deploy: `databricks bundle deploy`
- Databricks run: `databricks bundle run job_name`

## Architecture
- `src/jobs/` — Entry points (one file per Spark job)
- `src/transforms/` — Pure transformation functions (DataFrame in → DataFrame out)
- `src/readers/` — Data source readers (S3, JDBC, Kafka, API)
- `src/writers/` — Data sink writers (Delta, Parquet, JDBC)
- `src/schemas/` — StructType schema definitions
- `src/utils/` — Shared helpers (logging, config, spark session factory)
- `src/quality/` — Data quality checks (Great Expectations or custom)
- `tests/` — Mirrors src/ structure
- `tests/fixtures/` — Small sample DataFrames for unit tests
- `dags/` — Airflow DAGs (if Airflow orchestrated)
- `conf/` — Environment configs (dev.yaml, staging.yaml, prod.yaml)

## Conventions
- **Separate transforms from I/O**: Transform functions take DataFrames and return DataFrames. They never read from or write to storage. This makes them unit-testable.
- **Schema-first**: Define StructType schemas in `src/schemas/` before writing transforms. Validate input DataFrames against expected schema at job entry point.
- **Explicit column selection**: Never use `df.select("*")`. Always select explicit columns after joins to prevent ambiguity and control output schema.
- **Partition strategy**: Write output partitioned by date column. Use `coalesce()` or `repartition()` to control file count (target 128MB-1GB per file).
- **Delta Lake for all managed tables**: Use Delta for ACID transactions, time travel, MERGE for upserts, and schema evolution.
- **Config-driven jobs**: All paths, table names, date ranges, and thresholds come from config files or job arguments. Never hardcoded.
- **Idempotent writes**: Every job must produce the same output when run twice for the same date. Use MERGE or overwrite partition, never append-only for managed tables.
- **Logging**: Use Python logging, not print(). Log job start, row counts, partition info, and job end.

## Common Workflows
- **Add a new job**: Create transform in `src/transforms/` → test with chispa → create job entry point in `src/jobs/` → add schema in `src/schemas/` → add DAG task or Databricks workflow
- **Add a new transform**: Pure function in `src/transforms/` → unit test with sample DataFrame in `tests/fixtures/` → use in job
- **Debug a failed job**: Read Spark UI / driver logs → identify stage that failed → check for data skew, OOM, schema mismatch → fix transform → rerun for specific partition
- **Backfill**: Run job with `--start-date` and `--end-date` arguments → chunk by month for large ranges → verify row counts → rebuild downstream

## Testing Strategy
- **Unit tests**: Test transform functions with small in-memory DataFrames using chispa for assertions. No cluster needed.
- **Integration tests**: Test readers/writers against local storage or test databases. Use `spark.conf.set("spark.sql.shuffle.partitions", "1")` for speed.
- **Data quality tests**: Assert row counts, null percentages, value ranges, and uniqueness on output DataFrames before writing.
- **Schema tests**: Validate that input DataFrames match expected StructType before processing.

## Self-Healing Protocol
Job fails → read driver/executor logs → classify (OOM/skew/schema/data-quality/infra) → fix:
- OOM → increase executor memory or repartition before heavy operations
- Skew → salted join or broadcast join for small dimension tables
- Schema mismatch → update reader schema or add column mapping
- Data quality → investigate source, fix transform or add handling
- Infra → report to user
Max 3 attempts.

## What NOT to Do
- No `collect()` on large DataFrames (OOM on driver)
- No UDFs when native Spark functions exist (UDFs disable optimization)
- No hardcoded paths, table names, or dates
- No writing without partitioning strategy
- No append-only writes for tables that need idempotency (use MERGE or overwrite)
- No `df.count()` in production transforms (triggers full scan — use for logging only)
- No schema inference in production (`spark.read.option("inferSchema", True)` is slow and unstable)
- No joins without explicit column selection after (prevents ambiguous column errors)
