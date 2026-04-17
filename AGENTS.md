# Agent Coordination

This file defines **when and how** agents are spawned. For rules that apply inside every agent (authority hierarchy, output format, read-only discipline, quality calibration), see `agent-base.md` — which is loaded into every agent spawn automatically by the skills that run them.

## Coordination principles

1. **CLAUDE.md first.** All agents read project conventions from CLAUDE.md before acting.
2. **Read-only by default.** Only `evaluator-optimizer` can edit files.
3. **Max depth 1.** Sub-agents never spawn other sub-agents.
4. **Main session decides.** Agents report findings; only the main session acts on them.
5. **Deduplicate on spawn.** When triggers overlap, the orchestrator merges with priority order: security > data > performance > ux > devx.

## Universal agents

| Agent | Spawned by | Model | Turns |
|---|---|---|---|
| `code-reviewer` | `/review-changes` base panel | sonnet | 8 |
| `test-runner` | `/review-changes` base panel, `/self-heal` | sonnet | 10 |
| `security-reviewer` | path triggers (`auth/**`, `api/**`), `--deep` | sonnet | 10 |
| `performance-reviewer` | path triggers (`api/**`, hot paths), `--deep` | sonnet | 10 |
| `tech-researcher` | `/research` skill | sonnet | 25 |
| `devx-auditor` | path triggers (`package.json`, CI configs) | sonnet | 12 |
| `evaluator-optimizer` | explicit user request with defined metric | opus | 15 |
| `ux-reviewer` | path triggers (`components/**`, `pages/**`) | sonnet | 10 |
| `agentx-auditor` | `/audit-guidance`, after new conventions | sonnet | 10 |
| `toolkit-auditor` | `/toolkit-audit` | sonnet | 15 |

## Data agents (enabled when data tools detected)

| Agent | Spawned by | Model | Turns |
|---|---|---|---|
| `data-reviewer` | path triggers (`*.sql`, `models/**`) | sonnet | 12 |
| `data-quality-checker` | `/quality-check`, `/review-models` | sonnet | 10 |
| `query-optimizer` | perf concerns on SQL, `/review-models --deep` | sonnet | 10 |
| `schema-auditor` | path triggers (`migrations/**`, `sources.yml`) | sonnet | 12 |
| `pipeline-reviewer` | path triggers (`dags/**`, `flows/**`) | sonnet | 12 |
| `lineage-analyzer` | `/schema-change`, model-graph changes | sonnet | 12 |

## Orchestration patterns

### Post-change code review
```
Edit → orchestrator hook matches changed paths against triggers
     → /review-changes (or auto-spawn if autonomy=high)
     → base panel (code + test) + triggered agents in parallel
     → main session synthesizes and acts in severity order
```

### Post-change data review
```
SQL edit → data-reviewer + query-optimizer (if perf concern)
        (+ lineage-analyzer if model structure changed)
        → main session synthesizes
        → fix in dependency order (staging first)
        → re-verify
```

### Self-healing loop
```
Run tests → fail → test-runner diagnoses → minimal fix → retest
         → pass? done.
         → fail? retry (max 3).
         → still failing? escalate with diagnosis.
```

### Schema change
```
Source schema changed → schema-auditor + lineage-analyzer in parallel
                     → impact report with blast radius
                     → fix staging → test → intermediate → test → marts → test
```

### New project
```
/create <stack> → scaffold → .scaffold-meta.json
                → /init (skips detection, asks preset + autonomy)
                → CLAUDE.md + agents + hooks + rules generated
                → initial commit
```

### Research before implementing
```
Unfamiliar tech → /research → tech-researcher (25 turns, external only)
               → decide approach → implement → post-change review
```

## Budget discipline

`/review-changes` reads `toolkit.orchestrator.budgetTokens`. If the panel would exceed budget:
- `balanced` / `budget-first`: drop triggers in reverse priority order, keep code + test + highest-priority triggered.
- `quality-first`: ask the user before spawning.

When `--deep` is passed, this check is suppressed — assumed intentional.
