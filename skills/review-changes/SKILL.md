---
name: review-changes
description: Full multi-agent review pipeline. Spawns code-reviewer, test-runner, and performance-reviewer in parallel on recent changes.
allowed-tools: Read Glob Grep Bash Agent
---

## Step 1: Find changed files
Run `git diff --name-only HEAD~1` or `git diff --staged --name-only`.

## Step 2: Spawn agents in parallel
1. **code-reviewer**: "Review these files: [list]"
2. **test-runner**: "Run tests and diagnose failures"
3. **performance-reviewer**: "Check these files for perf issues: [list]" (only if changes touch async, DB, API, or loops)

If .sql or dbt model files are in the changes, also spawn:
4. **data-reviewer**: "Review these SQL models: [list]"

## Step 3: Synthesize
```
## Review Summary

### Critical (must fix)
### High Priority
### Medium
### Low / Info
### Test Results
```

## Step 4: Offer to fix critical/high issues (with confirmation).

## When NOT to Use
- Single-line typo fix (just commit it)
- Only documentation changed (use devx-auditor directly)
- Only need tests run (use test-runner directly)

## Common Rationalizations

| What the agent thinks | Why it's wrong |
|---|---|
| "The change is small, skip the review" | Small changes can introduce critical bugs |
| "Performance review isn't needed here" | If it touches I/O, queries, or async — it needs perf review |
| "I'll just run code-reviewer" | Single-perspective review misses entire categories |

## Red Flags
- Skipping agents to save time
- Not waiting for all agents before synthesizing
- Ignoring critical findings because "it works"
- Reporting raw agent output without prioritizing

## Verification
- [ ] All applicable agents were spawned
- [ ] Findings are deduplicated and prioritized
- [ ] Critical issues addressed before declaring review complete
- [ ] Test suite passes
