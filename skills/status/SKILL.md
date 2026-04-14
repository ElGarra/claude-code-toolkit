---
name: status
description: Shows current toolkit configuration — agents, skills, hooks, rules, and health indicators.
allowed-tools: Read Glob Grep
---

Quick health check of the toolkit configuration:

1. Count agents: `Glob .claude/agents/*/AGENT.md`
2. Count skills: `Glob .claude/skills/*/SKILL.md`
3. Count rules: `Glob .claude/rules/*.md`
4. Read `.claude/settings.json` for hooks and permissions
5. Check CLAUDE.md line count
6. Check if AGENTS.md exists

Present as:
```
Toolkit Status:
  Agents:  [N] loaded ([list names])
  Skills:  [N] available ([list /names])
  Rules:   [N] path-scoped ([list names + paths])
  Hooks:   [N] configured ([list events])
  CLAUDE.md: [N] lines ([OK if <200, WARN if >200])
  AGENTS.md: [exists/missing]
```
