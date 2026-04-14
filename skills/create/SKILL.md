---
name: create
description: "Scaffold a new project from scratch with production-ready structure, config, tests, CI, Docker, and Claude Code toolkit — all wired up. Use when starting a brand new project."
argument-hint: <stack> [project-name] — e.g. "fastapi my-api", "django myapp", "dbt analytics", "pyspark etl-pipeline", "typescript-node api"
allowed-tools: Read Glob Grep Bash Write Edit
---

## Overview
Create a complete, production-ready project from zero. Scaffolds directory structure, starter files, configs, Docker setup, CI pipeline, tests, and then runs /init to wire up the full Claude Code toolkit. The result is a project you can `cd` into and start coding immediately.

## When to Use
- Starting a brand new project
- Bootstrapping a microservice, API, data pipeline, or data warehouse
- You want a project that follows best practices from line one

## When NOT to Use
- Project already exists (use /init instead)
- You just need a single file (use /scaffold instead)
- You want to add a feature to an existing project

## Process

### Step 1: Determine stack and project name
Parse $ARGUMENTS for stack and name. If not provided or ambiguous, ask:

```
What are you building?

  SWE:
    typescript-node  — TypeScript + Node.js API (Fastify, Prisma, Vitest)
    fastapi          — Python + FastAPI (SQLAlchemy, Alembic, pytest)
    django           — Python + Django + DRF (Celery, PostgreSQL, pytest)

  Data Engineering:
    dbt              — dbt + SQL warehouse (BigQuery/Snowflake/Redshift/Postgres)
    airflow          — Airflow + Python pipelines
    pyspark          — PySpark + Delta Lake (Databricks/EMR/Dataproc)

  Project name? (default: my-project)
```

If the user says a stack not in this list, still proceed — use the closest blueprint as a starting point and adapt.

### Step 2: Load blueprint
Read the matching blueprint from `references/blueprints/<stack>.md`. This defines:
- Directory structure with every starter file
- File contents (minimal but functional)
- Dependencies and versions
- Docker and CI configuration
- Test setup

### Step 3: Create project root
```bash
mkdir -p <project-name>
cd <project-name>
git init
```

### Step 4: Scaffold all files from blueprint
Create every file defined in the blueprint. For each file:
- Use the exact content from the blueprint
- Replace `{{PROJECT_NAME}}` with the actual project name
- Replace `{{PYTHON_VERSION}}` with latest stable (3.12)
- Replace `{{NODE_VERSION}}` with latest LTS (20)

### Step 5: Install dependencies
Run the stack's install command:
- `npm install` for Node.js
- `pip install -e ".[dev]"` for Python
- `dbt deps` for dbt
- Skip if install would fail (missing system deps) — note what the user needs to install

### Step 6: Run initial tests
Run the test command to verify the scaffold works:
- All starter tests should pass
- If they don't, fix before continuing

### Step 7: Copy toolkit and run /init
```bash
# Copy toolkit components into the new project
cp -r <toolkit-path>/agents .claude/agents
cp -r <toolkit-path>/skills .claude/skills
cp -r <toolkit-path>/hooks .claude/hooks
cp -r <toolkit-path>/references .claude/references
cp <toolkit-path>/AGENTS.md ./AGENTS.md
```

Then run the /init skill. It will:
- Detect the stack from the files just created
- Generate CLAUDE.md from reality
- Configure hooks for the right formatters
- Select the right agents
- Generate path-scoped rules

### Step 8: Initial commit
```
git add -A
git commit -m "Initial project scaffold — <stack>

Created with claude-code-toolkit /create
Includes: project structure, starter code, tests, CI, Docker, Claude Code config"
```

### Step 9: Show result
```
Project created: <project-name>/

Structure:
  <tree output>

What's ready:
  ✓ Project structure with starter code
  ✓ Test suite (X tests passing)
  ✓ Docker setup
  ✓ CI pipeline (GitHub Actions)
  ✓ Claude Code toolkit (X agents, Y skills)
  ✓ CLAUDE.md with your conventions
  ✓ Initial git commit

Next steps:
  cd <project-name>
  <dev server command>        — start coding
  /self-heal                  — auto-fix when tests break
  /review-changes             — review before committing
```

## Common Rationalizations

| What the agent thinks | Why it's wrong |
|---|---|
| "I'll create a minimal project and add structure later" | Structure added later never matches conventions. Start right |
| "Tests can come later" | A project without tests from day one never gets tests |
| "Docker isn't needed yet" | Docker from day one means "works on my machine" is never a problem |
| "I'll skip CI for now" | CI catches issues before they compound. Add it first, not last |

## Red Flags
- Creating files not in the blueprint without asking
- Skipping test creation
- Not running tests to verify the scaffold works
- Not running /init after scaffolding
- Hardcoding environment-specific values

## Verification
- [ ] All blueprint files created
- [ ] Tests pass
- [ ] Dev server starts (where applicable)
- [ ] Docker builds (where applicable)
- [ ] /init completed successfully
- [ ] CLAUDE.md generated
- [ ] Initial git commit created
