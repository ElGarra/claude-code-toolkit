---
name: quality-check
description: Data quality audit. Spawns data-quality-checker and test-runner in parallel. Data-specific skill.
argument-hint: [model-name or "all"]
allowed-tools: Read Glob Grep Bash Agent
---

## Step 1: Identify models ($ARGUMENTS or recently changed)

## Step 2: Spawn in parallel
1. **data-quality-checker**: "Audit test coverage for: [models]"
2. **test-runner**: "Run dbt test --select [models] and diagnose failures"

## Step 3: Synthesize into quality report with coverage table, failures, and missing tests.

## Step 4: Offer to generate missing schema.yml entries for required tests.
