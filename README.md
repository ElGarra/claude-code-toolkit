# Claude Code Toolkit

Production-ready Claude Code setup for any project. One repo, any stack. Self-healing code, multi-agent review, automated quality gates — configured in 2 minutes.

## Quick Start

### Option A: Add to an existing project
```bash
# 1. Clone
git clone https://github.com/elgarra/claude-code-toolkit.git

# 2. Copy into your project
cp -r claude-code-toolkit/agents     your-project/.claude/agents
cp -r claude-code-toolkit/skills     your-project/.claude/skills
cp -r claude-code-toolkit/hooks      your-project/.claude/hooks
cp -r claude-code-toolkit/references your-project/.claude/references
cp    claude-code-toolkit/AGENTS.md  your-project/AGENTS.md

# 3. Open Claude Code in your project and run:
/init
```

`/init` scans your project, detects your stack, and generates everything: CLAUDE.md, settings, rules, hook config.

### Option B: Create a new project from scratch
```bash
# 1. Clone the toolkit
git clone https://github.com/elgarra/claude-code-toolkit.git

# 2. Open Claude Code in the toolkit directory and run:
/create fastapi my-api
```

`/create` scaffolds a complete project — source code, tests, Docker, CI, and the full Claude Code toolkit — in one command. Available stacks: `typescript-node`, `fastapi`, `django`, `dbt`, `airflow`, `pyspark`.

## What This Solves

Without a toolkit, you repeat yourself every session: "use 2 spaces", "run pytest not jest", "don't delete that". Claude has no memory of your project conventions, no automated safety nets, and no structured review process.

With this toolkit:
- **CLAUDE.md** tells Claude your conventions, commands, and architecture — loaded every session, automatically
- **Agents** review your code in parallel (quality, tests, performance, data) with deep operational discipline
- **Skills** give you one-command workflows: `/self-heal`, `/review-changes`, `/research`
- **Hooks** auto-format on save and block dangerous commands before they run
- **Rules** load context-specific conventions only when you edit matching files

## How Stack Detection Works

The toolkit is **stack-agnostic by design**. Agents never hardcode commands, paths, or framework details. Instead:

1. `/init` scans your project for manifest files:
   - `package.json` → Node.js/TypeScript (detects Vitest, Jest, ESLint, Prettier from dependencies)
   - `pyproject.toml` / `setup.cfg` → Python (detects pytest, ruff, mypy, FastAPI, Django)
   - `go.mod` → Go (detects gofmt, go test)
   - `Cargo.toml` → Rust (detects cargo test, rustfmt, clippy)
   - `dbt_project.yml` → dbt (detects warehouse from profiles, sqlfluff)
   - `dags/` directory → Airflow/Dagster/Prefect
   - `.github/workflows/` → CI commands

2. `/init` generates a **CLAUDE.md** specific to your project with:
   - Your actual test/lint/format/build commands
   - Your actual project structure
   - Conventions inferred from your codebase
   - Self-healing protocol tuned to your tools

3. Agents read CLAUDE.md to learn your stack. The same `code-reviewer` works for TypeScript, Python, Go, Rust, or SQL — it adapts by reading your project's rules, not by containing framework-specific logic.

4. `/init` selects which agents and skills to activate:
   - Every project gets 10 universal agents (code-reviewer, test-runner, performance-reviewer, security-reviewer, tech-researcher, devx-auditor, evaluator-optimizer, agentx-auditor, ux-reviewer, toolkit-auditor)
   - Projects with dbt/SQL/Airflow/Dagster/Prefect also get 6 data agents (data-reviewer, data-quality-checker, query-optimizer, schema-auditor, pipeline-reviewer, lineage-analyzer)

**This means: no templates to maintain, no stack-specific branches.** When your project changes (add a linter, switch test frameworks), run `/init` again and it regenerates from reality.

## Cloud Stacks (AWS, GCP, Azure)

Cloud provider is handled through CLAUDE.md, not through separate toolkit configurations. Here's why:

Cloud provider affects two things in practice:
1. **Data warehouse dialect** — BigQuery (GCP), Redshift (AWS), Synapse (Azure), Snowflake (multi-cloud)
2. **Infrastructure commands** — `gcloud`, `aws`, `az` CLI tooling

Both are captured naturally:
- `/init` detects your warehouse from dbt profiles or connection configs and puts it in CLAUDE.md
- The `query-optimizer` agent reads CLAUDE.md to know which warehouse you use, then applies platform-specific optimization guidance (partition pruning for BQ, sort/dist keys for Redshift, clustering for Snowflake)
- Cloud CLI commands go into the CLAUDE.md `## Commands` section during `/init`
- Pre-bash hooks can be extended to add cloud-specific guardrails (e.g., block `gcloud app deploy` without confirmation)

**There is no "AWS toolkit" vs "GCP toolkit."** The same agents handle every cloud — they read your CLAUDE.md to know which one you use. This is the same principle as stack detection: generate from reality, don't maintain separate configurations.

## Architecture

```
Always loaded ─── CLAUDE.md ─────────────── Project conventions, commands, structure
                      │
Auto-activated ── .claude/rules/ ────────── Path-scoped (load only when editing matching files)
                      │
Invisible ─────── .claude/hooks/ ────────── Auto-format on save, block dangerous commands
                      │
You invoke ────── .claude/skills/ ───────── /self-heal, /review-changes, /research...
                      │
Spawned ──────── .claude/agents/ ────────── Parallel specialist workers with own context
                      │
Coordination ─── AGENTS.md ──────────────── Orchestration patterns and authority hierarchy
```

### How These Layers Interact

**On every session start**: Claude reads CLAUDE.md automatically. It now knows your test command, your project structure, your conventions. No prompting needed.

**When you edit a file**: Hooks auto-format it (prettier for .ts, ruff for .py, sqlfluff for .sql, gofmt for .go, rustfmt for .rs). If the file matches a rule path pattern, that rule's conventions load into context.

**When you run `/review-changes`**: The skill spawns code-reviewer + test-runner + performance-reviewer + security-reviewer in parallel (+ data-reviewer if SQL files changed). Each agent reads CLAUDE.md, reviews the changes, and reports back. The main session synthesizes findings.

**When you run `/self-heal`**: The skill runs your test command, reads failures, makes a minimal fix, retests — up to 3 attempts. If it can't fix it, it escalates with a diagnosis.

**When tests fail in a data project**: The same self-healing loop applies but through the data lens. `/pipeline-heal` reads task logs, classifies the failure (schema drift, data quality, syntax, timeout, dependency), and applies the appropriate fix strategy.

## Agents

### Agent Design Philosophy

Every agent in this toolkit follows the same principles from [Cnsfeir](https://github.com/cnsfeir):

- **80-180 lines of deep operational discipline** — not simplified summaries. Each agent has specific behavior rules, anti-goals, workflow steps, and structured output formats.
- **Read-only by default** — review agents cannot edit files. This is a safety boundary. Only `evaluator-optimizer` can edit, and only with explicit metrics and baselines.
- **Authority hierarchy** — agents read CLAUDE.md first, then AGENTS.md, then fall back to language/framework best practices.
- **Evidence-driven** — every finding must cite actual code. Generic advice is explicitly prohibited.
- **Turn-budgeted** — each agent has a strict turn limit to prevent token waste. Tech-researcher gets 25 (research needs breadth) but must reserve 3 for synthesis.

### Universal Agents (10)

| Agent | Purpose | Turns |
|-------|---------|-------|
| `code-reviewer` | Rule compliance, edge cases, consistency, maintainability | 8 |
| `test-runner` | Execute tests, diagnose failures, classify errors, suggest fixes | 10 |
| `performance-reviewer` | Async bottlenecks, N+1 queries, I/O efficiency, hot-path analysis | 10 |
| `security-reviewer` | OWASP Top 10, injection, auth, secrets, access control | 10 |
| `tech-researcher` | External research before implementing unfamiliar tech | 25 |
| `devx-auditor` | Documentation drift detection — README, setup guides, scripts | 12 |
| `evaluator-optimizer` | Metrics-driven optimization with experiment loops (CAN EDIT FILES) | 15 |
| `agentx-auditor` | Curates CLAUDE.md — decides what deserves to become a rule | 10 |
| `ux-reviewer` | User-facing clarity, flow, error states, accessibility | 10 |
| `toolkit-auditor` | Meta: audits the toolkit configuration itself | 15 |

### Data Agents (6) — included when dbt/SQL/Airflow detected

| Agent | Purpose | Turns |
|-------|---------|-------|
| `data-reviewer` | SQL quality, layer conventions, join correctness, NULL handling, idempotency | 12 |
| `data-quality-checker` | Test coverage audit — PK tests, not_nulls, freshness, relationships | 10 |
| `query-optimizer` | SQL performance per warehouse (BigQuery/Snowflake/Redshift/PostgreSQL) | 10 |
| `schema-auditor` | Schema drift detection, full downstream impact trace, fix ordering | 12 |
| `pipeline-reviewer` | DAG reliability — retries, timeouts, idempotency, alerting (Airflow/Dagster/Prefect) | 12 |
| `lineage-analyzer` | Dependency graph tracing, blast radius, pattern violation detection | 12 |

## Skills (16)

| Skill | Invoke | What It Does |
|-------|--------|-------------|
| **Setup** | | |
| `create` | `/create <stack> [name]` | Scaffold a new project from scratch with full toolkit |
| `init` | `/init` | Scans project, detects stack, generates CLAUDE.md + settings + rules + hooks |
| `welcome` | `/welcome` | First-session orientation — what's configured, what to try |
| `status` | `/status` | Shows current toolkit configuration |
| **Development** | | |
| `self-heal` | `/self-heal` | Run tests → fail → diagnose → fix → retest (max 3 attempts) |
| `review-changes` | `/review-changes` | Spawns 3+ agents in parallel for comprehensive review |
| `research` | `/research <topic>` | Pre-implementation research with source hierarchy |
| `scaffold` | `/scaffold <feature>` | Generate new files matching existing project patterns |
| **Maintenance** | | |
| `audit-guidance` | `/audit-guidance` | Checks if CLAUDE.md is still accurate |
| `toolkit-audit` | `/toolkit-audit` | Full audit of agents, skills, hooks, rules, settings |
| `toolkit-improve` | `/toolkit-improve` | Interactive toolkit improvement from friction you've noticed |
| **Data** (included when detected) | | |
| `pipeline-heal` | `/pipeline-heal` | Self-healing for pipeline failures (reads logs, classifies, fixes) |
| `quality-check` | `/quality-check` | Data quality audit across models |
| `review-models` | `/review-models` | Multi-agent SQL model review |
| `backfill` | `/backfill` | Safe incremental backfill with validation |
| `schema-change` | `/schema-change` | Handle schema drift with impact analysis |

### Reference Checklists

Supplementary material in `references/` that agents can consult on demand without bloating their own definitions:

| Reference | Used By |
|-----------|---------|
| `security-checklist.md` | security-reviewer, code-reviewer |
| `testing-patterns.md` | test-runner, data-quality-checker |
| `performance-checklist.md` | performance-reviewer, query-optimizer |
| `blueprints/*.md` | /create skill — full project scaffolding definitions |

## Hooks

Auto-configured by `/init` based on your project's actual tools.

### post-edit.sh — Auto-format on save
Dispatches by file extension:
- `.ts`, `.tsx`, `.js`, `.jsx` → prettier (if installed)
- `.py` → ruff format (if installed)
- `.sql` → sqlfluff fix (if installed)
- `.go` → gofmt
- `.rs` → rustfmt

### pre-bash.sh — Guardrails
Blocks dangerous commands before they execute:
- `rm -rf /`, `DROP DATABASE`, `git push --force` to main
- Warns on production operations (deploy, migrate in prod)
- Customizable per project

## Self-Improving Toolkit

The toolkit audits and improves itself over time:

1. **Use it daily.** Notice friction — a command that's wrong in CLAUDE.md, an agent that misses something, a hook that triggers on the wrong file type.

2. **Run `/toolkit-improve`**. Describe the friction. The toolkit-auditor agent analyzes all components and proposes specific fixes. You approve or reject each one.

3. **Run `/toolkit-audit` monthly.** A full health check: is CLAUDE.md under 200 lines? Are agent descriptions clear? Do hooks match your actual file types? Are there gaps?

4. **The agentx-auditor runs proactively.** After you establish new conventions or discover recurring pitfalls, it evaluates whether the lesson should become a permanent CLAUDE.md rule — and keeps the file concise by merging rather than appending.

## Example CLAUDE.md Files

These show what `/init` generates for each stack. Use them as reference, not as templates to copy.

| Stack | File |
|-------|------|
| TypeScript + Node.js | [`examples/typescript-node.md`](examples/typescript-node.md) |
| Python + FastAPI | [`examples/python-fastapi.md`](examples/python-fastapi.md) |
| Python + Django | [`examples/python-django.md`](examples/python-django.md) |
| dbt + BigQuery | [`examples/dbt-bigquery.md`](examples/dbt-bigquery.md) |
| Airflow + Python | [`examples/airflow-python.md`](examples/airflow-python.md) |
| PySpark + Delta Lake | [`examples/pyspark-data-engineering.md`](examples/pyspark-data-engineering.md) |

## Customization

### Add a custom agent
```
mkdir .claude/agents/my-agent/
```
Create `AGENT.md` with this structure:
```yaml
---
name: my-agent
description: "When to spawn this agent and what it does."
tools: Read, Grep, Glob
model: sonnet
maxTurns: 10
---

Instructions: role, authority hierarchy, core behaviors, workflow, output format, quality bar.
```

### Add a custom skill
```
mkdir .claude/skills/my-skill/
```
Create `SKILL.md` with steps the main agent should follow when you invoke `/my-skill`.

### Add a path-scoped rule
```
# .claude/rules/api-routes.md
---
paths: ["src/routes/**", "src/api/**"]
---
Conventions specific to API route files.
```

## Design Decisions

**Why one repo instead of separate SWE/data toolkits?**
Agents are stack-agnostic. `/init` picks the right ones based on what it detects. A TypeScript project gets 10 agents. A dbt project gets 16. No separate toolkit needed.

**Why generate instead of template?**
Templates go stale. `/init` scans your actual project files and generates config from what's really there. No maintained templates to keep current.

**Why are agents read-only?**
Safety. A code-reviewer that can edit code is a code-reviewer that can break code. Only `evaluator-optimizer` can edit, and only with explicit metrics, baselines, and stopping conditions.

**Why 80-180 lines per agent?**
Depth matters. A 40-line agent gives Claude a vague sense of what to do. A 120-line agent with specific behavior rules, anti-goals, failure classification, and structured output format produces consistently better reviews. The difference is operational discipline.

**Why turn budgets?**
Without limits, agents explore endlessly and burn tokens. A 10-turn budget forces focused work. Tech-researcher gets 25 (research needs breadth), but must reserve 3 for synthesis.

**Why no cloud-specific configuration?**
Cloud provider is a property of your project, not of the toolkit. CLAUDE.md captures which warehouse you use, which CLI tools are available, and what cloud-specific commands exist. Agents read CLAUDE.md. Maintaining separate AWS/GCP/Azure branches would be a maintenance burden for zero benefit.

## Credits

- Agent architecture patterns from [Cnsfeir](https://github.com/cnsfeir) — authority hierarchy, read-only by default, structured output, deep operational discipline
- Hooks automation patterns from [Ruflo](https://github.com/ruvnet/ruflo)
- Task coordination concepts from [Paperclip](https://github.com/paperclipai/paperclip)
- Built on [Claude Code](https://docs.anthropic.com/en/docs/claude-code) native features

## License

MIT
