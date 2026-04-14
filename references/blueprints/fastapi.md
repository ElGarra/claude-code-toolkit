# Blueprint: Python + FastAPI

## Stack
- Language: Python {{PYTHON_VERSION}}
- Framework: FastAPI + Uvicorn
- Database: PostgreSQL via SQLAlchemy 2.0 + Alembic
- Testing: pytest + httpx
- Linting: ruff
- Type checking: mypy (strict)
- CI: GitHub Actions

## Directory Structure
```
{{PROJECT_NAME}}/
├── app/
│   ├── api/
│   │   ├── __init__.py
│   │   └── health.py
│   ├── core/
│   │   ├── __init__.py
│   │   ├── config.py
│   │   └── database.py
│   ├── models/
│   │   └── __init__.py
│   ├── schemas/
│   │   └── __init__.py
│   ├── services/
│   │   └── __init__.py
│   ├── __init__.py
│   └── main.py
├── tests/
│   ├── __init__.py
│   ├── conftest.py
│   └── test_health.py
├── alembic/
│   ├── versions/
│   │   └── .gitkeep
│   ├── env.py
│   └── script.py.mako
├── .github/
│   └── workflows/
│       └── ci.yml
├── .env.example
├── .gitignore
├── alembic.ini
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
    "fastapi>=0.115.0",
    "uvicorn[standard]>=0.32.0",
    "sqlalchemy>=2.0.0",
    "alembic>=1.14.0",
    "psycopg2-binary>=2.9.0",
    "pydantic-settings>=2.6.0",
]

[project.optional-dependencies]
dev = [
    "pytest>=8.3.0",
    "pytest-asyncio>=0.24.0",
    "httpx>=0.28.0",
    "ruff>=0.8.0",
    "mypy>=1.13.0",
]

[tool.pytest.ini_options]
testpaths = ["tests"]
asyncio_mode = "auto"

[tool.ruff]
target-version = "py312"
line-length = 100

[tool.ruff.lint]
select = ["E", "F", "I", "N", "UP", "B", "SIM"]

[tool.mypy]
strict = true
```

### app/main.py
```python
from fastapi import FastAPI

from app.api.health import router as health_router

app = FastAPI(title="{{PROJECT_NAME}}")

app.include_router(health_router, prefix="/api")
```

### app/api/health.py
```python
from fastapi import APIRouter

router = APIRouter()


@router.get("/health")
async def health_check() -> dict[str, str]:
    return {"status": "ok"}
```

### app/core/config.py
```python
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    database_url: str = "postgresql://postgres:postgres@localhost:5432/{{PROJECT_NAME}}"
    environment: str = "development"
    debug: bool = False

    model_config = {"env_prefix": "", "case_sensitive": False}


settings = Settings()
```

### app/core/database.py
```python
from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker

from app.core.config import settings

engine = create_engine(settings.database_url)
SessionLocal = sessionmaker(bind=engine)


class Base(DeclarativeBase):
    pass


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
```

### tests/conftest.py
```python
import pytest
from fastapi.testclient import TestClient

from app.main import app


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)
```

### tests/test_health.py
```python
from fastapi.testclient import TestClient


def test_health_check(client: TestClient) -> None:
    response = client.get("/api/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}
```

### .env.example
```
DATABASE_URL=postgresql://postgres:postgres@localhost:5432/{{PROJECT_NAME}}
ENVIRONMENT=development
```

### .gitignore
```
__pycache__/
*.py[cod]
*.egg-info/
dist/
.env
.mypy_cache/
.pytest_cache/
.ruff_cache/
.venv/
```

### Dockerfile
```dockerfile
FROM python:{{PYTHON_VERSION}}-slim

WORKDIR /app
COPY pyproject.toml ./
RUN pip install --no-cache-dir .
COPY . .
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

### docker-compose.yml
```yaml
services:
  app:
    build: .
    ports:
      - "8000:8000"
    environment:
      - DATABASE_URL=postgresql://postgres:postgres@db:5432/{{PROJECT_NAME}}
    depends_on:
      db:
        condition: service_healthy

  db:
    image: postgres:16
    environment:
      POSTGRES_DB: {{PROJECT_NAME}}
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
    ports:
      - "5432:5432"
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
    services:
      postgres:
        image: postgres:16
        env:
          POSTGRES_DB: test
          POSTGRES_USER: postgres
          POSTGRES_PASSWORD: postgres
        ports: ["5432:5432"]
        options: --health-cmd pg_isready --health-interval 10s --health-timeout 5s --health-retries 5

    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "{{PYTHON_VERSION}}"
      - run: pip install -e ".[dev]"
      - run: ruff check .
      - run: mypy .
      - run: pytest
        env:
          DATABASE_URL: postgresql://postgres:postgres@localhost:5432/test
```

### alembic.ini
```ini
[alembic]
script_location = alembic
sqlalchemy.url = postgresql://postgres:postgres@localhost:5432/{{PROJECT_NAME}}
```

### README.md
```markdown
# {{PROJECT_NAME}}

## Setup
\`\`\`bash
pip install -e ".[dev]"
docker compose up db -d
alembic upgrade head
uvicorn app.main:app --reload
\`\`\`

## Commands
- `uvicorn app.main:app --reload` — dev server
- `pytest` — run tests
- `ruff check .` — lint
- `ruff format .` — format
- `mypy .` — type check
- `alembic revision --autogenerate -m "desc"` — new migration
- `alembic upgrade head` — apply migrations
\`\`\`
```
