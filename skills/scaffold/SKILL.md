---
name: scaffold
description: Scaffold a new feature with tests, following project conventions. Detects patterns from existing code.
argument-hint: <feature description>
allowed-tools: Read Glob Grep Write Edit
---

Scaffold: $ARGUMENTS

1. Read CLAUDE.md for conventions and structure
2. Find the correct location based on project architecture
3. Read existing code in that area for patterns (naming, imports, test style)
4. Create implementation file matching existing patterns
5. Create test file with at least one smoke test
6. Don't over-scaffold — minimal skeleton with TODO comments for business logic

## When NOT to Use
- Modifying existing files (just edit them directly)
- The project has no existing pattern for this type of file (establish manually first)

## Common Rationalizations

| What the agent thinks | Why it's wrong |
|---|---|
| "I'll create a better pattern than what exists" | Match the existing pattern. Consistency beats novelty |
| "I'll add all the boilerplate they might need" | Minimal skeleton. Extra code is extra maintenance |
| "I don't need to check existing files first" | You'll invent a new pattern that doesn't match. Always read first |

## Verification
- [ ] New files are in the correct directory per CLAUDE.md architecture
- [ ] Naming matches existing project conventions
- [ ] Imports would resolve correctly
- [ ] Test file follows project test patterns
