---
name: init
description: Setup wizard — scans your project, detects your stack, and generates a customized Claude Code configuration (CLAUDE.md, rules, hooks, settings). Run this once after copying the toolkit into your project.
argument-hint: [--force to overwrite existing config]
allowed-tools: Read Glob Grep Bash Write Edit
---

You are the toolkit setup wizard. Scan this project and generate a tailored Claude Code configuration.

## Step 0: CHECK — Was this project just created by /create?

If a `.claude/agents/` directory already exists AND CLAUDE.md does not yet exist, the project was likely just scaffolded by /create. In this case, skip Step 1 detection (the stack is already known from the scaffolded files) and proceed directly to Step 2.

If CLAUDE.md already exists and --force was not passed, warn the user and ask before overwriting.

## Step 1: DETECT — Scan for build files and tools

Look for these files (in order) and note what you find:

**Package managers & languages:**
- `package.json` → Node.js/TypeScript (check for `typescript` in deps)
- `pyproject.toml` / `setup.py` / `requirements.txt` → Python
- `go.mod` → Go
- `Cargo.toml` → Rust
- `pom.xml` / `build.gradle` → Java/Kotlin
- `Gemfile` → Ruby

**Data tools:**
- `dbt_project.yml` → dbt (check `profile` for warehouse type)
- `profiles.yml` → dbt warehouse config
- `dags/` directory → Airflow
- `dagster.yaml` / `setup.py` with dagster → Dagster
- `prefect.yaml` → Prefect
- pyspark in dependencies → PySpark (check for Delta Lake, Databricks)
- `databricks.yml` / `bundle.yaml` → Databricks Workflows

**Frameworks (from dependencies):**
- Express, Fastify, Koa, Hono → Node API
- Next.js, Nuxt, Remix, SvelteKit → Full-stack
- React, Vue, Angular, Svelte → Frontend
- Django, Django REST Framework → Python API (Django)
- Flask, FastAPI → Python API
- Spring Boot → Java API

**Testing tools (from dependencies or config):**
- Jest, Vitest, Mocha → JS test
- pytest, unittest → Python test
- `go test` → Go test
- Cargo test → Rust test
- dbt test → dbt test

**Linters/formatters (from dependencies or config):**
- prettier, eslint, biome → JS/TS
- ruff, black, flake8, mypy → Python
- sqlfluff, sqlfmt → SQL
- gofmt, golangci-lint → Go
- rustfmt, clippy → Rust

**CI/CD:**
- `.github/workflows/` → GitHub Actions
- `.gitlab-ci.yml` → GitLab CI
- `Jenkinsfile` → Jenkins

## Step 2: SCAN — Map the project structure

Use Glob to discover the actual directory layout:
- `**/*.ts`, `**/*.py`, `**/*.go`, `**/*.rs`, `**/*.sql` — which languages exist
- `src/`, `lib/`, `app/`, `pkg/` — code directories
- `tests/`, `test/`, `__tests__/`, `*_test.go` — test locations
- `models/`, `dbt/`, `dags/`, `pipelines/` — data directories

## Step 3: ASK — Only what you can't detect

Present your findings and ask for confirmation:

```
I detected:
  Language: TypeScript + Python
  Framework: Next.js (frontend) + FastAPI (backend)
  Database: PostgreSQL (from docker-compose)
  Testing: Jest (frontend) + pytest (backend)
  Linting: eslint + prettier (frontend) + ruff (backend)
  CI: GitHub Actions
  Data tools: none detected

Is this correct? Anything to add or change?
```

## Step 4: GENERATE CLAUDE.md

Create CLAUDE.md with:

```markdown
# [Project Name]

## Stack
[Detected stack — language, framework, database, etc.]

## Commands
[Actual commands discovered from package.json/Makefile/pyproject.toml]
- Build: [detected]
- Test: [detected]
- Lint: [detected]
- Format: [detected]
- Type check: [detected]

## Architecture
[Actual directory structure from scan]
- [dir/] — [purpose inferred from contents]

## Conventions
[Language-appropriate conventions]

## Self-Healing Protocol
When tests fail after a code change:
1. Read the full error output
2. Identify root cause (don't guess)
3. Fix the minimal code needed
4. Re-run only the failing test
5. If passes, run the full suite
6. Maximum 3 fix attempts before escalating

## What NOT to Do
- Don't add features beyond what was asked
- Don't refactor surrounding code during a bug fix
- Don't create abstractions for one-time operations
```

## Step 5: SELECT AGENTS

Based on detection, copy the right agents to `.claude/agents/`:

**Always include (universal):**
- code-reviewer
- test-runner
- performance-reviewer
- tech-researcher
- devx-auditor
- evaluator-optimizer
- agentx-auditor
- ux-reviewer
- security-reviewer
- toolkit-auditor

**Include if data tools detected:**
- data-reviewer (if .sql files or dbt found)
- data-quality-checker (if dbt found)
- query-optimizer (if .sql files found)
- schema-auditor (if dbt or database migrations found)
- pipeline-reviewer (if Airflow/Dagster/Prefect found)
- lineage-analyzer (if dbt found)

Tell the user which agents were included and which were skipped, and why.

## Step 6: SELECT SKILLS

**Always include:**
- self-heal, review-changes, research, scaffold
- audit-guidance, toolkit-audit, toolkit-improve
- welcome, status

**Include if data tools detected:**
- pipeline-heal, quality-check, review-models, backfill, schema-change

## Step 7: GENERATE RULES

Create path-scoped rules based on ACTUAL directories found:

- If `src/api/` or `src/routes/` or `app/api/` exists → generate API rules
- If `tests/` or `__tests__/` or `*_test.*` exists → generate test rules
- If `models/` or `dbt/` exists → generate SQL model rules
- If `dags/` or `pipelines/` exists → generate pipeline rules
- If database ORM detected → generate database rules

Use the ACTUAL paths from the scan, not generic placeholders.

## Step 8: CONFIGURE HOOKS

Generate `.claude/hooks/post-edit.sh` with ONLY the detected formatters uncommented:
- Detected prettier → uncomment prettier line
- Detected ruff → uncomment ruff line
- Detected sqlfluff → uncomment sqlfluff line
- No formatter detected for a language → leave commented with note

Generate `.claude/hooks/pre-bash.sh` with dangerous patterns for the detected stack.

## Step 9: GENERATE SETTINGS

Create `.claude/settings.json` with:
- Permissions for detected tools (npm, dbt, pytest, cargo, etc.)
- Deny list for dangerous operations
- Hook configuration pointing to generated hook scripts

## Step 10: GENERATE AGENTS.md

Create AGENTS.md listing the selected agents with:
- When to spawn each one
- Orchestration patterns appropriate for the detected stack

## Step 11: SMOKE TEST

Run the detected test command to verify the setup works:
```
Running: [test command]... X tests passed ✓
Running: [lint command]... No issues ✓
```

## Step 12: SHOW NEXT STEPS

```
Setup complete! Your toolkit includes:
  ✓ X agents (Y universal + Z data-specific)
  ✓ N skills
  ✓ M path-scoped rules
  ✓ Auto-format hook (prettier + ruff)
  ✓ Safety guardrails hook

Try these first:
  /welcome          — Learn what's available
  /self-heal        — Auto-fix failing tests
  /review-changes   — Multi-agent code review
  /toolkit-audit    — Audit this setup later

Files created:
  CLAUDE.md, AGENTS.md, .claude/settings.json,
  .claude/agents/*, .claude/skills/*, .claude/hooks/*, .claude/rules/*
```

## Rules
- NEVER generate placeholder content — use actual detected values
- If you can't detect something, ask instead of guessing
- Existing CLAUDE.md should not be overwritten unless --force is passed
- If .claude/ already exists, warn and ask before overwriting
- Keep CLAUDE.md under 200 lines
