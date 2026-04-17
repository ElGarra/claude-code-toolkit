---
name: create
description: "Scaffold a new project from scratch with production-ready structure, config, tests, CI, Docker, and Claude Code toolkit. Asks only the project name, writes a scaffold-meta file, and auto-invokes /init which skips detection. Use when starting a brand new project."
argument-hint: <stack> [project-name] — e.g. "fastapi my-api", "django myapp", "dbt analytics". Add --no-init to skip the wizard.
allowed-tools: Read Glob Grep Bash Write Edit Skill
---

You scaffold a complete, production-ready project, then hand off to `/init` for toolkit configuration. Because you wrote every file, `/init` does not need to re-detect anything — you leave it a metadata file.

## When to use
- Starting a brand new project.
- Bootstrapping a microservice, API, data pipeline, or data warehouse.

## When NOT to use
- Project already exists → use `/init`.
- Just need a single file → use `/scaffold`.

## Step 1: Parse arguments

Expect `<stack> [name] [flags]`.

Stacks: `typescript-node | fastapi | django | dbt | airflow | pyspark`.

If stack is missing or ambiguous, ask once with a compact list.

If name is missing, ask: `"Project name? (default: my-project)"`.

Honor `--no-init` to skip Step 7.

## Step 2: Load blueprint

Read `references/blueprints/<stack>.md`. It defines:
- Directory structure and all starter files
- Dependencies
- Docker and CI
- Test setup

## Step 3: Create project root

```bash
mkdir -p <name>
cd <name>
git init -q
```

## Step 4: Scaffold files

Create every file from the blueprint. Substitutions:
- `{{PROJECT_NAME}}` → actual name
- `{{PYTHON_VERSION}}` → 3.12
- `{{NODE_VERSION}}` → 20

## Step 5: Install dependencies

Run the stack's install command:
- `npm install` for Node.js
- `pip install -e ".[dev]"` for Python
- `dbt deps` for dbt

If install fails from missing system deps, note what the user needs to install and continue.

## Step 6: Write scaffold-meta.json

Before running `/init`, write `.claude/.scaffold-meta.json` so `/init` can skip detection:

```json
{
  "scaffoldedBy": "/create",
  "stack": "<stack>",
  "language": "<language>",
  "framework": "<framework>",
  "testRunner": "<detected>",
  "linter": "<detected>",
  "formatter": "<detected>",
  "database": "<detected>",
  "warehouse": "<detected-if-data>",
  "dirs": {
    "src": "<path>",
    "tests": "<path>",
    "api": "<path-if-exists>",
    "frontend": "<path-if-exists>",
    "models": "<path-if-data>",
    "dags": "<path-if-data>"
  },
  "dependencies": ["<top-5-relevant>"]
}
```

## Step 7: Auto-invoke /init

Unless `--no-init` was passed, call `/init`. It will:
- Read `.scaffold-meta.json` and skip detection.
- Jump straight to the summary screen with everything pre-filled.
- Ask only the high-signal questions: preset, autonomy, CLAUDE.md extras.

## Step 8: Initial commit

```bash
git add -A
git commit -m "Initial project scaffold — <stack>"
```

## Step 9: Show result

```
Project created: <name>/

Scaffolded:
  ✓ Project structure + starter code
  ✓ Test suite (X tests passing)
  ✓ Docker setup
  ✓ CI pipeline
  ✓ Claude Code toolkit — preset: {{PRESET}}, autonomy: {{AUTONOMY}}
  ✓ CLAUDE.md tailored to this stack
  ✓ Initial git commit

Next:
  cd <name>
  <dev command>         — start coding
  /welcome              — tour your new setup
  /review-changes       — review before committing
  /reconfigure          — tweak anything
```

## Red flags

- Skipping tests or Docker because "not needed yet".
- Hardcoding env-specific values in starter files.
- Skipping `/init` without `--no-init`.
- Creating files not in the blueprint without asking.

## Verification checklist

- [ ] All blueprint files created
- [ ] Tests pass
- [ ] Dev server or build starts (where applicable)
- [ ] `.scaffold-meta.json` written
- [ ] `/init` completed (unless `--no-init`)
- [ ] Initial git commit created
