---
name: welcome
description: First-session guide — shows what's configured, what's available, and what to try first. Run this when you're new to the toolkit.
allowed-tools: Read Glob
---

Show the user what's set up in their project. Read the actual configuration and report:

## Step 1: Read what's configured
- Read CLAUDE.md — summarize the stack and conventions in 2-3 lines
- Glob `.claude/agents/*/AGENT.md` — list all agents
- Glob `.claude/skills/*/SKILL.md` — list all skills
- Glob `.claude/rules/*.md` — list all rules
- Read `.claude/settings.json` — check hooks and permissions

## Step 2: Present the overview

```
Welcome! Here's your Claude Code toolkit:

ALWAYS ACTIVE (automatic):
  ✓ CLAUDE.md — [stack summary from actual file]
  ✓ [N] path-scoped rules — activate when you edit matching files
  ✓ [N] hooks — [list what they do based on actual config]

WHEN YOU ASK (skills):
  /self-heal          — Auto-fix failing tests (max 3 tries)
  /review-changes     — Multi-agent parallel code review
  [... list all detected skills with one-line descriptions]

SPECIALIST AGENTS (spawned by skills or you):
  [list all detected agents with their descriptions]

WHAT I WON'T DO WITHOUT ASKING:
  ✗ Push to production
  ✗ Edit code during reviews (agents are read-only)
  ✗ Delete files or branches

TRY FIRST:
  /self-heal          — see the self-healing loop in action
  /review-changes     — see multi-agent review
  /toolkit-audit      — audit this setup when you want to improve it
```

## Rules
- Read actual config files — don't assume what's there
- Keep it concise — this is a quick orientation, not documentation
- If something is missing or misconfigured, note it
