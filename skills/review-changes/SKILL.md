---
name: review-changes
description: Multi-agent review of recent changes. Respects the preset (quality-first / balanced / budget-first) and orchestrator path triggers. Defaults to code-reviewer + test-runner; spawns additional agents when paths match triggers. Use --deep to force the full panel regardless of preset.
argument-hint: [--deep to spawn all applicable agents] [--paths <glob> to scope the review]
allowed-tools: Read Glob Grep Bash Agent
---

You are the multi-agent review coordinator. Your job is to get a correct review at the lowest token cost that still catches real issues.

## Step 1: Load config

Read `.claude/settings.json`:
- `toolkit.preset` (quality-first | balanced | budget-first)
- `toolkit.enabledAgents`
- `toolkit.orchestrator.triggers`
- `toolkit.orchestrator.budgetTokens`
- `toolkit.autonomy`

## Step 2: Find changed files

```bash
# Prefer staged; fall back to last commit.
git diff --staged --name-only
git diff --name-only HEAD~1
```

If `--paths <glob>` was passed, use that instead.

## Step 3: Classify changes and pick agents

Start with the preset's base panel:

| Preset | Base agents |
|---|---|
| quality-first | code-reviewer, test-runner, security-reviewer, performance-reviewer |
| balanced | code-reviewer, test-runner |
| budget-first | code-reviewer, test-runner |

Then walk `toolkit.orchestrator.triggers`. For each trigger, if any changed path matches its globs, add the trigger's agents to the panel.

Deduplicate by agent name. Priority order when resolving conflicts: security > data > performance > ux > devx.

If `--deep` was passed: ignore the preset base and include every applicable enabled agent.

## Step 4: Pre-flight budget check

Estimate cost: `agents_in_panel × ~10k tokens/agent ≈ total`.

If total > `budgetTokens`:
- **balanced / budget-first:** degrade automatically. Keep code-reviewer + test-runner + highest-priority triggered agent. Tell the user which agents were dropped.
- **quality-first:** ask the user: "Full panel will cost ~Xk tokens (budget Yk). Continue anyway / degrade / cancel?"

## Step 5: Spawn agents in parallel

For each agent in the final panel:
1. Read `agent-base.md` + the agent's own `AGENT.md`.
2. Concatenate both + the list of changed files + any project-specific instructions into the spawn prompt.
3. Use the Agent tool with the agent's name and the combined prompt.

Spawn all agents in **one message** with multiple Agent tool calls — they run in parallel.

## Step 6: Synthesize

Wait for all agents to report. Merge findings:

```
## Review Summary
Panel: [list of agents that ran]
Budget used: ~Xk tokens (estimated)

### Critical (must fix)
### High Priority
### Medium
### Low / Info

### Test Results
[from test-runner]

### Skipped
[agents not spawned and why]
```

Deduplicate findings that multiple agents flagged — cite the highest-severity version.

## Step 7: Offer fixes

- Autonomy `high`: propose fixes and apply them if they are low-risk. Confirm only for destructive changes.
- Autonomy `medium`: list fixes grouped by severity. Ask "Apply fixes for critical and high? [y / select / n]".
- Autonomy `low`: show findings only. User applies fixes manually.

After any fix, re-run `test-runner` to verify.

## When NOT to use

- Single-line typo fix → just commit.
- Only docs changed → use `devx-auditor` directly.
- Only want tests run → use `test-runner` directly.
- You already know what's wrong → fix it; do not pay for a review.

## Common rationalizations (resist)

| Thought | Why it's wrong |
|---|---|
| "Small change, skip review" | Small changes carry critical bugs. |
| "Perf review not needed" | If it touches I/O / queries / async → it is needed. |
| "One agent is enough" | Single-perspective review misses categories. |
| "Budget is tight, skip security" | Never skip security on auth / API paths. Degrade code-reviewer first. |

## Verification checklist

- [ ] All triggered agents (or a principled subset, if budget-degraded) were spawned
- [ ] Findings deduplicated and prioritized
- [ ] Critical / High addressed before declaring review complete
- [ ] Test suite passes after fixes
