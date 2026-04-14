# Agent Orchestration Guide

## Design Principles
1. **Read-only by default** — only evaluator-optimizer can edit files
2. **Evidence-based** — every finding cites actual code, not generic advice
3. **Parallel-safe** — all review agents run simultaneously without conflicts
4. **Turn-budgeted** — every agent has a strict max turn limit
5. **CLAUDE.md is the source of truth** — agents read it first, always
6. **Stack-agnostic** — agents learn your stack from CLAUDE.md, never hardcode it

## Universal Agents (every project)

| Agent | When to Spawn | Model | Turns | Tools |
|-------|--------------|-------|-------|-------|
| code-reviewer | After every code change | sonnet | 8 | Read, Grep, Glob |
| test-runner | After every code edit | sonnet | 10 | Read, Grep, Glob, Bash |
| performance-reviewer | Changes to hot paths, async, DB queries, loops | sonnet | 10 | Read, Grep, Glob |
| tech-researcher | Before implementing unfamiliar tech | sonnet | 25 | WebFetch, WebSearch |
| devx-auditor | Changes to build, config, deps, docs | sonnet | 12 | Read, Grep, Glob |
| evaluator-optimizer | Metrics-driven optimization needed | opus | 15 | Read, Grep, Glob, Bash, Edit, Write |
| agentx-auditor | New conventions or recurring pitfalls | sonnet | 10 | Read, Grep, Glob |
| ux-reviewer | Changes to user-facing surfaces | sonnet | 10 | Read, Grep, Glob |
| security-reviewer | Changes to auth, input handling, API boundaries, secrets | sonnet | 10 | Read, Grep, Glob |
| toolkit-auditor | Periodic toolkit health check | sonnet | 15 | Read, Grep, Glob |

## Data Agents (included by /init when data tools detected)

| Agent | When to Spawn | Model | Turns | Tools |
|-------|--------------|-------|-------|-------|
| data-reviewer | SQL model or transformation changes | sonnet | 12 | Read, Grep, Glob |
| data-quality-checker | Model changes (test coverage audit) | sonnet | 10 | Read, Grep, Glob |
| query-optimizer | Slow queries, cost concerns, large tables | sonnet | 10 | Read, Grep, Glob |
| schema-auditor | Source schema drift or column changes | sonnet | 12 | Read, Grep, Glob |
| pipeline-reviewer | DAG/pipeline definition changes | sonnet | 12 | Read, Grep, Glob |
| lineage-analyzer | Model additions, dependency restructuring | sonnet | 12 | Read, Grep, Glob |

## Orchestration Patterns

### Post-Change Review (code)
```
Code change → spawn in parallel:
  code-reviewer + test-runner + performance-reviewer + security-reviewer
→ main session reads all reports
→ fix critical/high findings
→ re-verify with test-runner
```

### Post-Change Review (data)
```
SQL change → spawn in parallel:
  data-reviewer + data-quality-checker + query-optimizer
  (+ lineage-analyzer if model structure changed)
→ main session reads all reports
→ fix in dependency order (staging first)
→ re-verify
```

### Self-Healing Loop
```
Run tests → fail → diagnose root cause → minimal fix → retest
→ pass? done
→ fail? retry (max 3 attempts)
→ still failing? escalate to human with diagnosis
```

### Schema Change Pipeline
```
Source schema changed → spawn in parallel:
  schema-auditor + lineage-analyzer
→ impact report with blast radius
→ fix staging models first → test → fix intermediate → test → fix marts → test
```

### New Project Creation
```
/create <stack> [name]
→ load blueprint from references/blueprints/<stack>.md
→ scaffold all files → install deps → run tests
→ copy toolkit → /init auto-detects scaffolded stack
→ CLAUDE.md + agents + hooks + rules generated
→ initial git commit
```

### Pre-Implementation Research
```
Unfamiliar tech needed → tech-researcher
→ read findings and recommendation
→ decide approach → implement
```

## Authority Hierarchy
1. CLAUDE.md — project conventions, commands, architecture (highest authority)
2. AGENTS.md — orchestration patterns and coordination (this file)
3. Language/framework best practices — when no project rule exists
4. Codebase consistency — prefer matching existing patterns over textbook advice

## Coordination Rules
- Agents report to the main session, never to each other
- Main session synthesizes reports and decides what to act on
- Finding severity: critical > high > medium > low
- Never act on a low finding if high findings exist — fix in priority order
- Use sonnet for all review and analysis agents
- Use opus only for evaluator-optimizer (the only agent that edits files)
- If two agents produce conflicting recommendations, the main session decides based on project context
