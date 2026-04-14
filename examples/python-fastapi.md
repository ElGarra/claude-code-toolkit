# Example CLAUDE.md — Python + FastAPI

## Stack
- Language: Python 3.12
- Framework: FastAPI + Uvicorn
- Database: PostgreSQL via SQLAlchemy 2.0 + Alembic
- Testing: pytest + httpx
- Linting: ruff
- Type checking: mypy (strict)
- CI: GitHub Actions

## Commands
- Install: `pip install -e ".[dev]"`
- Test: `pytest`
- Test (verbose): `pytest -v`
- Test (single file): `pytest tests/test_users.py -v`
- Test (single test): `pytest tests/test_users.py::test_create_user -v`
- Lint: `ruff check .`
- Format: `ruff format .`
- Type check: `mypy .`
- Dev server: `uvicorn app.main:app --reload`
- Migrations: `alembic upgrade head`
- New migration: `alembic revision --autogenerate -m "description"`

## Architecture
- `app/` — Application root
- `app/api/` — Route handlers (one file per resource)
- `app/services/` — Business logic
- `app/models/` — SQLAlchemy models
- `app/schemas/` — Pydantic schemas (request/response)
- `app/core/` — Config, security, database connection
- `app/utils/` — Helpers
- `tests/` — Mirrors app/ structure
- `alembic/` — Database migrations

## Conventions
- Type hints on all function signatures
- Google-style docstrings on public functions
- Pydantic for all input validation
- Dependency injection via FastAPI Depends()
- Async endpoints for I/O-bound operations
- Repository pattern for database access
- One router per resource, mounted in app/main.py

## Common Workflows
- **Add a new endpoint**: Create Pydantic schemas in `app/schemas/`, service in `app/services/`, route in `app/api/`, test in `tests/`
- **Add a DB field**: Update model in `app/models/` → `alembic revision --autogenerate -m "add_field"` → `alembic upgrade head` → update schema + service + test
- **Debug a test**: `pytest tests/test_file.py::test_name -v --tb=long`

## Self-Healing Protocol
When tests fail: read error → identify root cause → minimal fix → re-run failing test → full suite → max 3 attempts.

## What NOT to Do
- No print() — use logging
- No raw SQL strings with f-strings (parameterized only)
- No business logic in route handlers
- No mutable default arguments
