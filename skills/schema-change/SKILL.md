---
name: schema-change
description: Handle upstream schema drift — detect changes, assess impact, update affected models. Data-specific skill.
argument-hint: [source-name]
allowed-tools: Read Glob Grep Bash Agent
---

## Step 1: Detect — focus on $ARGUMENTS or scan for compilation errors / source changes.

## Step 2: Spawn **schema-auditor** — "Analyze schema changes, trace all downstream impact."

## Step 3: Present impact report before making changes.

## Step 4: Fix affected models in dependency order (upstream first), with confirmation.

## When NOT to Use
- The schema change is a planned migration you're implementing (you already know the impact)
- The change is only additive (new column, no existing references break)

## Common Rationalizations

| What the agent thinks | Why it's wrong |
|---|---|
| "I'll just fix the staging model" | Trace the full chain — intermediate and mart models may also break |
| "The column rename won't break anything" | Grep for the old name across all models before assuming |
| "I'll fix downstream later" | Fix in dependency order NOW or downstream builds will fail |

## Verification
- [ ] All affected models identified (not just first-level)
- [ ] Fixes applied in dependency order (staging → intermediate → mart)
- [ ] Tests updated alongside model changes
- [ ] `dbt build --select affected_model+` passes

## Rules
- Fix upstream before downstream
- Update tests alongside models
- Flag removed columns as breaking changes
