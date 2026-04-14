---
name: pipeline-heal
description: Self-healing loop for data pipelines. Runs dbt/SQL tests, diagnoses errors, fixes models, re-verifies. Data-specific skill.
argument-hint: [model-name or "all"]
allowed-tools: Read Glob Grep Bash Edit
---

## Step 1: Discover commands
Read CLAUDE.md for dbt/test commands. If not found, scan dbt_project.yml, Makefile, package.json.

## Step 2: Compile and test
1. `dbt compile --select <model>` — catch ref/syntax errors
2. Fix compile errors if any
3. `dbt test --select <model>` — check data quality
4. If passes, `dbt run --select <model>` — build

## Step 3: Diagnose failures
Classify: schema-error | data-quality | sql-syntax | dependency | environment
- schema-error → check source, update staging
- sql-syntax → fix SQL
- data-quality → investigate, fix model or adjust test
- dependency → fix refs upstream
- environment → report to user

## Step 4: Fix and retry (max 3)
Minimal fix → re-compile → test → build

## Step 5: Verify downstream
`dbt test --select <model>+` (plus = downstream too)

## When NOT to Use
- The pipeline has never run successfully (setup issue, not heal issue)
- Failure is infrastructure (Airflow worker down, warehouse unreachable) — report, don't fix
- You need to change the data contract (requires human decision)

## Common Rationalizations

| What the agent thinks | Why it's wrong |
|---|---|
| "I'll just adjust the test threshold" | Fix the data, not the test — unless requirements changed |
| "Let me rebuild the whole DAG" | Start with the smallest failing scope — `--select model` not `--select all` |
| "The data quality test is too strict" | Investigate why it's failing before loosening the threshold |
| "I'll run against prod to test" | Never. Use dev target or `--target dev` |

## Red Flags
- Running dbt commands against production without explicit confirmation
- Changing test thresholds instead of fixing data
- Using `--full-refresh` on large tables as first resort
- Not verifying downstream after fixing upstream

## Verification
- [ ] Failing model compiles successfully
- [ ] Data quality tests pass for the fixed model
- [ ] Downstream models (`--select model+`) also pass
- [ ] No new failures introduced

## Rules
- Fix models, not tests (unless test is wrong)
- One fix per attempt
- Don't run against production without confirmation
