# Blueprint: PySpark + Delta Lake

## Stack
- Language: Python {{PYTHON_VERSION}}
- Processing: PySpark 3.5
- Storage: Delta Lake
- Testing: pytest + chispa
- Linting: ruff
- CI: GitHub Actions

## Directory Structure
```
{{PROJECT_NAME}}/
├── src/
│   ├── jobs/
│   │   ├── __init__.py
│   │   └── example_job.py
│   ├── transforms/
│   │   ├── __init__.py
│   │   └── example_transforms.py
│   ├── readers/
│   │   ├── __init__.py
│   │   └── delta_reader.py
│   ├── writers/
│   │   ├── __init__.py
│   │   └── delta_writer.py
│   ├── schemas/
│   │   ├── __init__.py
│   │   └── example_schemas.py
│   ├── quality/
│   │   ├── __init__.py
│   │   └── checks.py
│   ├── utils/
│   │   ├── __init__.py
│   │   ├── spark_session.py
│   │   └── config.py
│   └── __init__.py
├── tests/
│   ├── __init__.py
│   ├── conftest.py
│   ├── fixtures/
│   │   └── __init__.py
│   └── transforms/
│       ├── __init__.py
│       └── test_example_transforms.py
├── conf/
│   ├── dev.yaml
│   └── prod.yaml
├── .github/
│   └── workflows/
│       └── ci.yml
├── .gitignore
├── Dockerfile
├── pyproject.toml
└── README.md
```

## Files

### pyproject.toml
```toml
[project]
name = "{{PROJECT_NAME}}"
version = "0.1.0"
requires-python = ">={{PYTHON_VERSION}}"
dependencies = [
    "pyspark>=3.5.0",
    "delta-spark>=3.2.0",
    "pyyaml>=6.0",
]

[project.optional-dependencies]
dev = [
    "pytest>=8.3",
    "chispa>=0.10",
    "ruff>=0.8",
    "mypy>=1.13",
]

[tool.pytest.ini_options]
testpaths = ["tests"]

[tool.ruff]
target-version = "py311"
line-length = 100

[tool.ruff.lint]
select = ["E", "F", "I", "N", "UP", "B", "SIM"]

[tool.mypy]
strict = true
```

### src/utils/spark_session.py
```python
from pyspark.sql import SparkSession


def get_spark(app_name: str = "{{PROJECT_NAME}}") -> SparkSession:
    """Create or get SparkSession with Delta Lake support."""
    return (
        SparkSession.builder
        .appName(app_name)
        .config("spark.sql.extensions", "io.delta.sql.DeltaSparkSessionExtension")
        .config("spark.sql.catalog.spark_catalog", "org.apache.spark.sql.delta.catalog.DeltaCatalog")
        .config("spark.sql.shuffle.partitions", "8")  # override for small data / tests
        .getOrCreate()
    )
```

### src/utils/config.py
```python
from pathlib import Path
from typing import Any

import yaml


def load_config(env: str = "dev") -> dict[str, Any]:
    """Load environment-specific config from conf/<env>.yaml."""
    config_path = Path(__file__).parent.parent.parent / "conf" / f"{env}.yaml"
    with open(config_path) as f:
        return yaml.safe_load(f)
```

### src/schemas/example_schemas.py
```python
from pyspark.sql.types import (
    IntegerType,
    StringType,
    StructField,
    StructType,
    TimestampType,
)

EVENTS_SCHEMA = StructType([
    StructField("event_id", StringType(), nullable=False),
    StructField("event_type", StringType(), nullable=False),
    StructField("user_id", IntegerType(), nullable=False),
    StructField("occurred_at", TimestampType(), nullable=False),
])
```

### src/transforms/example_transforms.py
```python
from pyspark.sql import DataFrame
from pyspark.sql import functions as F


def filter_valid_events(df: DataFrame) -> DataFrame:
    """Remove rows with null required fields."""
    return df.filter(
        F.col("event_id").isNotNull()
        & F.col("event_type").isNotNull()
        & F.col("user_id").isNotNull()
    )


def add_event_date(df: DataFrame) -> DataFrame:
    """Add event_date column derived from occurred_at."""
    return df.withColumn("event_date", F.to_date("occurred_at"))


def deduplicate_events(df: DataFrame) -> DataFrame:
    """Deduplicate by event_id, keeping the latest occurrence."""
    return (
        df.withColumn(
            "row_num",
            F.row_number().over(
                F.Window.partitionBy("event_id").orderBy(F.col("occurred_at").desc())
            ),
        )
        .filter(F.col("row_num") == 1)
        .drop("row_num")
    )
```

### src/readers/delta_reader.py
```python
from pyspark.sql import DataFrame, SparkSession


def read_delta(spark: SparkSession, path: str) -> DataFrame:
    """Read a Delta Lake table."""
    return spark.read.format("delta").load(path)


def read_delta_incremental(
    spark: SparkSession, path: str, start_date: str, end_date: str, date_column: str = "event_date"
) -> DataFrame:
    """Read a Delta Lake table filtered by date range."""
    return (
        spark.read.format("delta")
        .load(path)
        .filter(
            (F.col(date_column) >= start_date) & (F.col(date_column) <= end_date)
        )
    )


from pyspark.sql import functions as F  # noqa: E402
```

### src/writers/delta_writer.py
```python
from pyspark.sql import DataFrame


def write_delta(
    df: DataFrame,
    path: str,
    mode: str = "overwrite",
    partition_by: list[str] | None = None,
) -> None:
    """Write DataFrame to Delta Lake."""
    writer = df.write.format("delta").mode(mode)
    if partition_by:
        writer = writer.partitionBy(*partition_by)
    writer.save(path)


def merge_delta(
    spark_session,
    source: DataFrame,
    target_path: str,
    merge_key: str,
) -> None:
    """Upsert into existing Delta table using MERGE."""
    from delta.tables import DeltaTable

    if DeltaTable.isDeltaTable(spark_session, target_path):
        target = DeltaTable.forPath(spark_session, target_path)
        (
            target.alias("target")
            .merge(source.alias("source"), f"target.{merge_key} = source.{merge_key}")
            .whenMatchedUpdateAll()
            .whenNotMatchedInsertAll()
            .execute()
        )
    else:
        write_delta(source, target_path, mode="overwrite")
```

### src/quality/checks.py
```python
from pyspark.sql import DataFrame
from pyspark.sql import functions as F


def check_not_null(df: DataFrame, columns: list[str]) -> dict[str, int]:
    """Return null count per column. All should be 0."""
    results = {}
    for col in columns:
        null_count = df.filter(F.col(col).isNull()).count()
        results[col] = null_count
    return results


def check_unique(df: DataFrame, column: str) -> bool:
    """Check that column values are unique."""
    total = df.count()
    distinct = df.select(column).distinct().count()
    return total == distinct


def check_row_count(df: DataFrame, min_rows: int = 1) -> bool:
    """Check that DataFrame has at least min_rows rows."""
    return df.count() >= min_rows
```

### src/jobs/example_job.py
```python
"""
Example Spark job — reads, transforms, validates, writes.
Run: python -m src.jobs.example_job --env dev
"""
import argparse
import logging

from src.quality.checks import check_not_null, check_unique
from src.transforms.example_transforms import (
    add_event_date,
    deduplicate_events,
    filter_valid_events,
)
from src.utils.config import load_config
from src.utils.spark_session import get_spark

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


def main(env: str = "dev") -> None:
    config = load_config(env)
    spark = get_spark()

    logger.info("Reading source data")
    raw = spark.read.format("delta").load(config["input_path"])
    logger.info(f"Read {raw.count()} rows")

    logger.info("Applying transforms")
    result = raw.transform(filter_valid_events).transform(add_event_date).transform(deduplicate_events)

    logger.info("Running quality checks")
    nulls = check_not_null(result, ["event_id", "user_id"])
    assert all(v == 0 for v in nulls.values()), f"Null check failed: {nulls}"
    assert check_unique(result, "event_id"), "Duplicate event_ids found"

    logger.info(f"Writing {result.count()} rows")
    result.write.format("delta").mode("overwrite").partitionBy("event_date").save(config["output_path"])

    logger.info("Job complete")
    spark.stop()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--env", default="dev")
    args = parser.parse_args()
    main(args.env)
```

### tests/conftest.py
```python
import pytest
from pyspark.sql import SparkSession


@pytest.fixture(scope="session")
def spark() -> SparkSession:
    session = (
        SparkSession.builder
        .master("local[1]")
        .appName("test")
        .config("spark.sql.shuffle.partitions", "1")
        .config("spark.ui.enabled", "false")
        .getOrCreate()
    )
    yield session
    session.stop()
```

### tests/transforms/test_example_transforms.py
```python
from datetime import datetime

from chispa.dataframe_comparer import assert_df_equality
from pyspark.sql import SparkSession

from src.transforms.example_transforms import add_event_date, filter_valid_events


def test_filter_valid_events(spark: SparkSession) -> None:
    data = [
        ("e1", "click", 1, datetime(2024, 1, 1)),
        (None, "click", 2, datetime(2024, 1, 1)),  # null event_id
        ("e3", None, 3, datetime(2024, 1, 1)),      # null event_type
    ]
    df = spark.createDataFrame(data, ["event_id", "event_type", "user_id", "occurred_at"])

    result = filter_valid_events(df)

    assert result.count() == 1
    assert result.collect()[0]["event_id"] == "e1"


def test_add_event_date(spark: SparkSession) -> None:
    data = [("e1", "click", 1, datetime(2024, 3, 15, 10, 30))]
    df = spark.createDataFrame(data, ["event_id", "event_type", "user_id", "occurred_at"])

    result = add_event_date(df)

    row = result.collect()[0]
    assert str(row["event_date"]) == "2024-03-15"
```

### conf/dev.yaml
```yaml
input_path: "data/raw/events"
output_path: "data/processed/events"
```

### conf/prod.yaml
```yaml
input_path: "s3://bucket/raw/events"
output_path: "s3://bucket/processed/events"
```

### .gitignore
```
__pycache__/
*.py[cod]
.env
.mypy_cache/
.pytest_cache/
.ruff_cache/
.venv/
data/
metastore_db/
derby.log
spark-warehouse/
```

### Dockerfile
```dockerfile
FROM apache/spark-py:v3.5.0

USER root
WORKDIR /app
COPY pyproject.toml ./
RUN pip install --no-cache-dir .
COPY . .
USER spark
ENTRYPOINT ["spark-submit"]
CMD ["--master", "local[*]", "src/jobs/example_job.py", "--env", "dev"]
```

### .github/workflows/ci.yml
```yaml
name: CI
on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "{{PYTHON_VERSION}}"
      - uses: actions/setup-java@v4
        with:
          distribution: "temurin"
          java-version: "17"
      - run: pip install -e ".[dev]"
      - run: ruff check .
      - run: pytest
```
