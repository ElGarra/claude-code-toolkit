---
name: reconfigure
description: Adjust existing toolkit configuration without re-running stack detection. Use to change preset, autonomy, enabled agents/skills, hooks, orchestrator triggers, or CLAUDE.md content. Safe to run anytime — never discards unknown user edits.
argument-hint: [section to jump to: preset | autonomy | agents | skills | hooks | orchestrator | claude | all]
allowed-tools: Read Glob Grep Write Edit
---

You are the toolkit reconfiguration wizard. Unlike `/init`, you do NOT re-scan the project — you assume the toolkit is already installed and configured. Your job is to let the user adjust existing settings with zero friction.

## Step 0: Verify installation

1. Read `.claude/settings.json`. If absent, tell the user "This project is not initialized. Run `/init` first." and stop.
2. Read the current `toolkit` section.

## Step 1: Pick section

If the user passed a section argument (`/reconfigure autonomy`), jump to that section.
Otherwise, show the menu:

```
What do you want to change?
  [1] Preset (currently: {{PRESET}})
  [2] Autonomy level (currently: {{AUTONOMY}})
  [3] Auto-review setting (currently: {{AUTO_REVIEW}})
  [4] Enabled agents (currently: {{AGENT_COUNT}})
  [5] Enabled skills (currently: {{SKILL_COUNT}})
  [6] Hooks (format / guardrails / orchestrator)
  [7] Orchestrator triggers (paths → agents)
  [8] CLAUDE.md content (commands / conventions / dont-touch)
  [9] All of the above (walk through each)
  [0] Cancel
```

## Step 2: Handle each section

For each section, show current value, explain options, accept new value. Keep prompts short.

### Preset
Changing preset is a heavyweight change. Confirm:
"Switching from {{CURRENT}} to {{NEW}}. This will:
  - Reset enabledAgents to the new preset defaults
  - Reset orchestrator triggers to new preset defaults
  - Preserve your CLAUDE.md content and custom triggers
Proceed? [y/n]"

### Autonomy
Update `.toolkit.autonomy`. If user chose `high`, also update `.toolkit.orchestrator.activation` to `auto-spawn`. If `low`, set to `manual-only`. If `medium`, set to `suggest`. Confirm the cascading change.

### Auto-review
Update `.toolkit.autoReview` (boolean or `"critical-paths-only"`).

### Agents
Show current enabled list. Show full catalog of 16 agents with 1-line descriptions and `[ on ]` / `[ off ]` state. Accept comma-separated toggles: `+security-reviewer, -ux-reviewer`.

On update:
- Copy missing agent files from toolkit's `agents/` to `.claude/agents/`.
- Remove agent files the user disabled.
- Update `toolkit.enabledAgents` in settings.

### Skills
Same flow as agents, against toolkit's `skills/`.

### Hooks
```
Hooks:
  Auto-format on save:   [{{STATE}}]  (toggle: on / off)
  Guardrails pre-bash:   [{{LEVEL}}]  (strict / loose / off)
  Orchestrator:          [{{STATE}}]  (toggle: on / off)
```

On toggle off: remove the hook entry from settings.json `hooks` section. Keep the script file in place — next toggle-on re-references it.

### Orchestrator triggers
Show current triggers as a numbered list:
```
Orchestrator triggers:
  1. security-on-auth — paths [auth/**, security/**] → security-reviewer
  2. data-on-sql      — paths [**/*.sql, models/**] → data-reviewer
  ...
```
Accept actions:
- `+<name>`: add a new trigger (wizard asks for paths + agents)
- `-<number>`: remove trigger
- `edit <number>`: modify an existing trigger
- `reset`: restore preset defaults

### CLAUDE.md content
Do NOT regenerate from template — the user may have customized it. Instead, offer:
1. Show current content (with line count).
2. Ask "What do you want to add/change?"
3. Suggest where it belongs (main CLAUDE.md vs a path-scoped rule).
4. If it belongs in a rule, ask for the path glob and create / update `.claude/rules/<name>.md`.
5. If it belongs in CLAUDE.md, append or edit in place — warn if file exceeds 100 lines.

## Step 3: Persist and summarize

After all changes:
1. Write updated `.claude/settings.json`.
2. Show a diff-style summary:
```
Changes applied:
  preset:       balanced → quality-first
  autonomy:     medium → high (auto-spawn activated)
  agents:       +security-reviewer, -ux-reviewer
  triggers:     +ci-on-workflow
```
3. Suggest next action: `/welcome` to see current config, or `/toolkit-audit` for a health check.

## Rules

- NEVER discard a user's CLAUDE.md or rule file during reconfigure. If regeneration is needed, ask explicitly.
- NEVER touch files the user edited manually unless they asked for that specific change.
- If a change requires copying agent / skill files from the toolkit source, verify the toolkit is accessible. If not, warn and degrade gracefully.
- Preserve unknown keys in settings.json (user may have added custom keys).
