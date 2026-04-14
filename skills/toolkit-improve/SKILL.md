---
name: toolkit-improve
description: Interactive improvement session. Reviews friction, proposes changes, applies with approval.
argument-hint: [area to focus: "hooks", "agents", "rules", "all"]
allowed-tools: Read Glob Grep Edit Write Agent
---

## Steps
1. If $ARGUMENTS given, focus there. Otherwise run /toolkit-audit first.
2. Ask: "What friction have you experienced? What did Claude miss recently?"
3. For each issue, trace to the right config layer, propose a specific change.
4. Show each change BEFORE applying. Apply only approved changes.
5. Verify consistency after all changes.
