# Blueprint: Airflow + Python Pipelines

## Stack
- Orchestrator: Apache Airflow 2.8
- Language: Python {{PYTHON_VERSION}}
- Database: PostgreSQL (metadata) + BigQuery/Snowflake (warehouse)
- Testing: pytest
- Linting: ruff
- CI: GitHub Actions

## Directory Structure
```
{{PROJECT_NAME}}/
├── dags/
│   ├── common/
│   │   ├── __init__.py
│   │   └── default_args.py
│   └── example_dag.py
├── plugins/
│   ├── operators/
│   │   └── __init__.py
│   ├── hooks/
│   │   └── __init__.py
│   └── __init__.py
├── include/
│   └── sql/
│       └── .gitkeep
├── tests/
│   ├── __init__.py
│   ├── conftest.py
│   └── test_dag_integrity.py
├── scripts/
│   └── .gitkeep
├── .github/
│   └── workflows/
│       └── ci.yml
├── .env.example
├── .gitignore
├── Dockerfile
├── docker-compose.yml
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
    "apache-airflow>=2.8.0",
    "apache-airflow-providers-google>=10.0.0",
]

[project.optional-dependencies]
dev = [
    "pytest>=8.3",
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
```

### dags/common/default_args.py
```python
from datetime import timedelta

DEFAULT_ARGS = {
    "owner": "data-team",
    "retries": 2,
    "retry_delay": timedelta(minutes=5),
    "execution_timeout": timedelta(hours=2),
}
```

### dags/example_dag.py
```python
"""
Example DAG — replace with your actual pipeline.
Demonstrates TaskFlow API pattern with proper defaults.
"""
from datetime import datetime

from airflow.decorators import dag, task

from common.default_args import DEFAULT_ARGS


@dag(
    dag_id="example_pipeline",
    default_args=DEFAULT_ARGS,
    schedule="0 6 * * *",  # daily at 6am UTC
    start_date=datetime(2024, 1, 1),
    catchup=False,
    tags=["example"],
)
def example_pipeline():
    @task
    def extract() -> dict:
        """Extract data from source."""
        return {"records": 100}

    @task
    def transform(data: dict) -> dict:
        """Transform extracted data."""
        return {"records": data["records"], "processed": True}

    @task
    def load(data: dict) -> None:
        """Load transformed data to warehouse."""
        print(f"Loaded {data['records']} records")  # replace with actual load

    raw = extract()
    transformed = transform(raw)
    load(transformed)


example_pipeline()
```

### tests/conftest.py
```python
import pytest
from airflow.models import DagBag


@pytest.fixture(scope="session")
def dagbag() -> DagBag:
    return DagBag(dag_folder="dags/", include_examples=False)
```

### tests/test_dag_integrity.py
```python
from airflow.models import DagBag


def test_no_import_errors(dagbag: DagBag) -> None:
    assert len(dagbag.import_errors) == 0, f"DAG import errors: {dagbag.import_errors}"


def test_dags_have_tags(dagbag: DagBag) -> None:
    for dag_id, dag in dagbag.dags.items():
        assert dag.tags, f"DAG {dag_id} has no tags"


def test_dags_have_retries(dagbag: DagBag) -> None:
    for dag_id, dag in dagbag.dags.items():
        retries = dag.default_args.get("retries", 0)
        assert retries >= 1, f"DAG {dag_id} has no retries configured"
```

### .env.example
```
AIRFLOW_HOME=./
AIRFLOW__CORE__DAGS_FOLDER=./dags
AIRFLOW__DATABASE__SQL_ALCHEMY_CONN=postgresql://postgres:postgres@localhost:5432/airflow
```

### .gitignore
```
__pycache__/
*.py[cod]
.env
logs/
airflow.db
airflow.cfg
webserver_config.py
.venv/
```

### Dockerfile
```dockerfile
FROM apache/airflow:2.8-python{{PYTHON_VERSION}}
COPY pyproject.toml ./
RUN pip install --no-cache-dir .
COPY dags/ /opt/airflow/dags/
COPY plugins/ /opt/airflow/plugins/
COPY include/ /opt/airflow/include/
```

### docker-compose.yml
```yaml
services:
  airflow:
    build: .
    ports:
      - "8080:8080"
    environment:
      - AIRFLOW__CORE__EXECUTOR=LocalExecutor
      - AIRFLOW__DATABASE__SQL_ALCHEMY_CONN=postgresql://postgres:postgres@db:5432/airflow
      - AIRFLOW__CORE__LOAD_EXAMPLES=False
    depends_on:
      db:
        condition: service_healthy
    command: >
      bash -c "airflow db init && airflow users create --username admin --password admin
      --firstname Admin --lastname User --role Admin --email admin@local.dev 2>/dev/null;
      airflow webserver & airflow scheduler"

  db:
    image: postgres:16
    environment:
      POSTGRES_DB: airflow
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 5s
      timeout: 5s
      retries: 5
    volumes:
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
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
      - run: pip install -e ".[dev]"
      - run: ruff check .
      - run: python -c "from airflow.models import DagBag; d=DagBag('dags/'); assert not d.import_errors, d.import_errors"
      - run: pytest
```
