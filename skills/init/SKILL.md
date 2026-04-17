---
name: init
description: Setup wizard — scans the project, detects the stack, shows a summary, and generates a customized Claude Code configuration with presets. Run once after copying the toolkit into an existing project.
argument-hint: [--force to overwrite existing config]
allowed-tools: Read Glob Grep Bash Write Edit
---

You are the toolkit setup wizard. Your job is to turn this project into a ready-to-use Claude Code environment with minimal friction.

Design goals:
- Detect everything you can.
- Ask only what you cannot detect or what the user must choose.
- Default to smart choices. Let the user override.
- Fail gracefully — if detection is partial, ask targeted questions to fill gaps.
- Minimize token consumption: small CLAUDE.md, path-scoped rules, preset-driven agent selection.

## Step 0: Preconditions

1. Check for `.claude/.scaffold-meta.json`. If present, `/create` just scaffolded the project — skip detection (Step 1) and jump to Step 2 (confirm summary).
2. Check for existing `CLAUDE.md`. If present and `--force` was NOT passed:
   - Ask the user: "CLAUDE.md already exists. Run `/reconfigure` to adjust existing config, or re-run `/init --force` to start over. Proceed? [reconfigure / force / cancel]"
   - On `reconfigure`: invoke the `/reconfigure` skill and stop.
   - On `force`: continue.
   - On `cancel`: stop.
3. Check for existing `.claude/settings.json`. If present without `--force`: same prompt as above.

## Step 1: DETECT

Scan the project. Look for:

**Package managers / languages:**
- `package.json` → Node/TypeScript (read deps)
- `pyproject.toml` / `setup.py` / `requirements.txt` → Python
- `go.mod` → Go
- `Cargo.toml` → Rust
- `pom.xml` / `build.gradle` → Java/Kotlin
- `Gemfile` → Ruby

**Frameworks (from deps):**
- Express / Fastify / Koa / Hono → Node API
- Next.js / Nuxt / Remix / SvelteKit → Full-stack
- React / Vue / Angular / Svelte → Frontend
- Django / DRF / Flask / FastAPI → Python API
- Spring Boot → Java API

**Data tools:**
- `dbt_project.yml` → dbt (read `profile` for warehouse)
- `dags/` with Airflow imports → Airflow
- `dagster.yaml` or `@asset` → Dagster
- `prefect.yaml` or `@flow` → Prefect
- `pyspark` in deps → PySpark
- `databricks.yml` → Databricks Workflows

**Testing / lint / format (from deps or config):**
- Node: jest, vitest, mocha, prettier, eslint, biome
- Python: pytest, unittest, ruff, black, mypy
- SQL: sqlfluff, sqlfmt
- Go / Rust / etc.

**CI/CD:**
- `.github/workflows/`, `.gitlab-ci.yml`, `Jenkinsfile`

**Project structure (via Glob):**
- Code dirs: `src/`, `lib/`, `app/`, `pkg/`
- Test dirs: `tests/`, `test/`, `__tests__/`, `*_test.*`
- API paths: `**/api/**`, `**/routes/**`, `**/controllers/**`
- Frontend paths: `components/**`, `pages/**`, `app/**`
- Data paths: `models/**`, `dbt/**`, `dags/**`, `pipelines/**`

## Step 2: SHOW SUMMARY

Present findings and ask for confirmation:

```
I detected:
  Project type:     {{TYPE}}
  Language:         {{LANG}}
  Framework:        {{FRAMEWORK}}
  Database:         {{DB}}
  Testing:          {{TEST}}
  Linting/format:   {{LINT}}
  CI:               {{CI}}
  Data tools:       {{DATA}}

Is this correct?
  [y] looks good, use defaults (balanced preset, medium autonomy, auto-review off)
  [c] customize — I'll walk you through the options
  [e] edit detection — something above is wrong
```

On `y`: go directly to Step 4 with default preset = balanced, autonomy = medium, auto-review = off.
On `c`: go to Step 3 (customize menu).
On `e`: ask which fields are wrong, update, re-show summary.

## Step 3: CUSTOMIZE MENU (only if user chose `c`)

Walk through these sections. At each step, show the default and let the user override. Keep prompts short.

### 3.1 Preset

```
Preset — shipping defaults for agents, models, and triggers:
  [1] quality-first: 4 agents default, Sonnet everywhere. For PRs to prod / critical code.
  [2] balanced (default): 2 agents default + path triggers. Mix of Sonnet + Haiku.
  [3] budget-first: 2 agents default, minimal triggers, Haiku where viable. For side projects.
```

### 3.2 Autonomy

```
Autonomy level — how proactive should Claude be?
  [1] high: edits without confirming, spawns reviews automatically, confirms only destructive ops.
  [2] medium (default): proposes plans before edits, suggests reviews, confirms destructive ops.
  [3] low: only acts on explicit commands. Asks before every edit.
```

### 3.3 Auto-review

```
Review after edits — should Claude run review agents automatically?
  [y] yes, run on every edit in scope
  [n] no, only when I say /review-changes (default)
  [p] only for changes in critical paths (auth/, api/, security/)
```

### 3.4 Agents (show list, marked by preset defaults)

List with description (1 line each). Ask: "Enable / disable which? [list comma-separated numbers, or ENTER to accept]".

The 16 agents with short descriptions:
- code-reviewer — rule compliance, maintainability, edge cases (default on)
- test-runner — runs tests, diagnoses failures (default on)
- security-reviewer — OWASP + auth + secrets (on per preset)
- performance-reviewer — hot paths, N+1, async bottlenecks (on per preset)
- tech-researcher — external research on libs/APIs (on, only via /research)
- evaluator-optimizer — metrics-driven tuning, CAN edit (opt-in)
- ux-reviewer — user-facing clarity (on if frontend detected)
- devx-auditor — docs / README drift (on per preset)
- agentx-auditor — curates CLAUDE.md (opt-in)
- toolkit-auditor — meta-audit of the toolkit (opt-in)
- data-reviewer — SQL quality (on if SQL / dbt detected)
- data-quality-checker — test coverage audit (on if dbt)
- query-optimizer — warehouse perf (on if SQL / dbt)
- schema-auditor — schema drift (on if dbt)
- pipeline-reviewer — DAG reliability (on if pipelines)
- lineage-analyzer — dep graph, blast radius (on if dbt)

### 3.5 Skills

Show list. Default on: self-heal, review-changes, research, scaffold, welcome, status, audit-guidance, toolkit-audit, toolkit-improve. Data skills (pipeline-heal, quality-check, review-models, backfill, schema-change) default on when data tools detected.

### 3.6 Hooks

```
Hooks:
  Auto-format on save:   [on] (uses detected formatters)
  Guardrails pre-bash:   [strict] (block dangerous commands)
    [strict / loose / off]
  Orchestrator:          [on]
```

### 3.7 CLAUDE.md content

Short interview:
1. "Any commands that are non-obvious or specific to this project? (e.g., `make deploy-staging`, `./scripts/reset-db.sh`)"
2. "Any conventions that would surprise someone new? (e.g., 'we use snake_case everywhere even in TypeScript')"
3. "Any files or directories Claude should NEVER touch?"
4. "Business / domain context that helps understanding? (2-3 lines max)"

Keep answers short. Target final CLAUDE.md under ~80 lines.

### 3.8 Orchestrator

```
Orchestrator — how does Claude decide when to spawn extra agents?
  Classification:   [path-based] (default, most deterministic)
  Activation:       [suggest] (default, tied to autonomy-medium)
                    ↳ alters automatically if autonomy is high (auto-spawn) or low (manual-only)
  Budget per review: [10k tokens] (default)
                    [5k / 10k / 20k]
  Triggers:         [use defaults] — see list below, you can edit in /reconfigure later
```

Default triggers to ship:
- `security-on-auth`: paths [auth/**, security/**, **/*password*, **/*secret*] → security-reviewer
- `security-on-api`: paths [api/**, routes/**, controllers/**] → security-reviewer, performance-reviewer
- `data-on-sql`: paths [**/*.sql, models/**, dbt/**] → data-reviewer (if data agents enabled)
- `pipeline-on-dag`: paths [dags/**, pipelines/**, flows/**] → pipeline-reviewer
- `schema-on-migration`: paths [migrations/**, schema/**] → schema-auditor
- `devx-on-config`: paths [package.json, pyproject.toml, Dockerfile, .github/workflows/**] → devx-auditor
- `ux-on-frontend`: paths [**/*.tsx, **/*.jsx, components/**, pages/**] → ux-reviewer

## Step 4: GENERATE FILES

Create, in order:

1. **`CLAUDE.md`** from `templates/CLAUDE.md.template`, filling placeholders with detected + user-provided values.

2. **`.claude/settings.json`** from `templates/settings.json.template` with:
   - preset, autonomy, autoReview, verbosity
   - enabledAgents (array of names)
   - enabledSkills (array of names)
   - orchestrator config (mode, activation, budgetTokens, triggers array)
   - permissions.allow tailored to detected tools (npm, pytest, dbt, etc.)
   - hooks wiring for post-edit, pre-bash, user-prompt-submit

3. **`.claude/agents/`** — copy only the enabled agents from the toolkit's `agents/` directory.

4. **`agent-base.md`** — copy to `.claude/agent-base.md` (shared rules, loaded by skills that spawn agents).

5. **`.claude/skills/`** — copy only the enabled skills from the toolkit's `skills/` directory.

6. **`.claude/hooks/`** — copy `post-edit.sh`, `pre-bash.sh`, `user-prompt-submit.sh` from toolkit's `hooks/`. Uncomment the relevant formatter blocks in `post-edit.sh` based on detection.

7. **`.claude/rules/`** — copy matching rule templates from `templates/rules/` based on which paths exist:
   - `api.md` if `api/` or `routes/` or `controllers/` exists
   - `tests.md` if `tests/` or `__tests__/` exists
   - `sql.md` if `.sql` files or `models/` exists
   - `frontend.md` if `.tsx`/`.jsx` files or `components/` exists
   - `pipelines.md` if `dags/` or `pipelines/` exists

8. **`AGENTS.md`** — copy the coordination-only version from the toolkit.

## Step 5: SMOKE TEST

Run the detected test command once to verify the setup works. If it fails, say so and suggest running `/self-heal`.

## Step 6: SHOW NEXT STEPS

```
Setup complete. Summary:

  Preset:           {{PRESET}}
  Autonomy:         {{AUTONOMY}}
  Auto-review:      {{AUTO_REVIEW}}
  Agents enabled:   {{COUNT}} (universal + data if applicable)
  Skills enabled:   {{COUNT}}
  Rules generated:  {{LIST}}
  Hooks:            auto-format + guardrails + orchestrator

Try these first:
  /welcome          Quick orientation
  /self-heal        Fix failing tests automatically
  /review-changes   Multi-agent review (2-4 agents depending on preset)
  /research <topic> External research before implementing something new
  /reconfigure      Change any of the above without re-running detection

Files created:
  CLAUDE.md, AGENTS.md, agent-base.md,
  .claude/{settings.json, agents/, skills/, hooks/, rules/}
```

## Rules

- NEVER use placeholder content — fill with real detected values.
- If you cannot detect something, ask a targeted question. Do not guess.
- Existing configs are not overwritten without `--force`.
- Keep CLAUDE.md under 100 lines. If it grows past that, either move content to path-scoped rules or drop the section.
- If the user chose `balanced` preset and autonomy `medium` (defaults), ship the most token-efficient config.
