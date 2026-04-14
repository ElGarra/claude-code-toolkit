# Example CLAUDE.md — Python + Django

## Stack
- Language: Python 3.12
- Framework: Django 5.1 + Django REST Framework
- Database: PostgreSQL
- Task queue: Celery + Redis
- Testing: pytest-django
- Linting: ruff
- Type checking: mypy
- CI: GitHub Actions

## Commands
- Install: `pip install -e ".[dev]"`
- Test: `pytest`
- Test (single app): `pytest apps/users/ -v`
- Test (single test): `pytest apps/users/tests/test_views.py::TestUserCreate -v`
- Lint: `ruff check .`
- Format: `ruff format .`
- Type check: `mypy .`
- Dev server: `python manage.py runserver`
- Migrations: `python manage.py migrate`
- New migration: `python manage.py makemigrations app_name`
- Shell: `python manage.py shell_plus`
- Create superuser: `python manage.py createsuperuser`
- Celery worker: `celery -A config worker -l info`
- Collect static: `python manage.py collectstatic --noinput`

## Architecture
- `config/` — Project settings, URLs, WSGI/ASGI, Celery config
- `config/settings/` — Split settings: base.py, local.py, production.py
- `apps/` — Django apps (one per domain)
- `apps/<name>/models.py` — Database models
- `apps/<name>/views.py` — API views (ViewSets or APIViews)
- `apps/<name>/serializers.py` — DRF serializers
- `apps/<name>/services.py` — Business logic (not in views or models)
- `apps/<name>/tasks.py` — Celery async tasks
- `apps/<name>/tests/` — Tests per app
- `apps/<name>/urls.py` — App-level URL routing
- `templates/` — Django templates (if server-rendered)
- `static/` — Static assets

## Conventions
- Type hints on all function signatures
- Business logic in `services.py`, never in views or models
- Fat models for data access methods, thin views for HTTP handling
- DRF serializers for all input validation
- Use `select_related()` and `prefetch_related()` to prevent N+1 queries
- Django signals only for truly decoupled cross-app events, not as a substitute for explicit calls
- Settings via environment variables (django-environ), never hardcoded
- Custom User model from day one (apps/users/models.py)
- Use Django's built-in auth, permissions, and CSRF protection

## Common Workflows
- **Add a new app**: `python manage.py startapp name` → move to `apps/` → add to INSTALLED_APPS → create models → makemigrations → migrate → add views + serializers + urls + tests
- **Add a DB field**: Update model → `python manage.py makemigrations` → `python manage.py migrate` → update serializer + tests
- **Add an async task**: Create in `apps/<name>/tasks.py` → call with `.delay()` → add test
- **Debug a test**: `pytest apps/name/tests/test_file.py::test_name -v --tb=long -s`

## Self-Healing Protocol
When tests fail: read error → identify root cause → minimal fix → re-run failing test → full suite → max 3 attempts.

## What NOT to Do
- No business logic in views (use services.py)
- No raw SQL with string formatting (use ORM or parameterized queries)
- No import-time database queries or heavy computation
- No hardcoded secrets or environment-specific values
- No fat views — if a view exceeds 20 lines, extract logic to a service
- No signals for same-app communication (explicit is better than implicit)
