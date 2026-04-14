---
name: backfill
description: Plan and execute a safe backfill for incremental models. Shows plan before executing. Data-specific skill.
argument-hint: <model-name> <start-date> <end-date>
allowed-tools: Read Glob Grep Bash
---

## Step 1: Read the model, understand incremental strategy and predicate.

## Step 2: Plan — date range, downstream dependencies, scope estimate, chunking.

## Step 3: Present plan with exact commands. DO NOT EXECUTE YET.
```
Model: <name> | Range: <start> to <end>
Strategy: <full-refresh | incremental with vars | chunked>
Downstream to rebuild: <list>
Commands: <exact dbt commands>
Risks: <what could go wrong>
```

## Step 4: Execute ONLY after user confirms.

## When NOT to Use
- The incremental model has never run (use `dbt run` first to establish baseline)
- You don't know the model's incremental strategy (read the SQL first)
- The backfill range exceeds 1 year without chunking strategy

## Common Rationalizations

| What the agent thinks | Why it's wrong |
|---|---|
| "Full refresh is simpler" | Full refresh on a 500GB table takes hours and costs real money |
| "I'll backfill the whole range at once" | Large ranges can timeout, OOM, or hit slot limits. Chunk it |
| "Downstream will update automatically" | Downstream models need explicit rebuild after backfill |

## Red Flags
- Executing before showing the plan to the user
- Using `--full-refresh` without knowing table size
- Not rebuilding downstream models after backfill
- Backfilling against production without explicit confirmation

## Verification
- [ ] Plan was shown and approved before execution
- [ ] Backfill completed without errors
- [ ] Row counts are reasonable for the date range
- [ ] Downstream models rebuilt and tests pass
- [ ] No duplicate rows (check PK uniqueness)

## Rules
- Never execute without showing plan first
- Never --full-refresh a large table without confirmation
- For large ranges, suggest chunking (month by month)
