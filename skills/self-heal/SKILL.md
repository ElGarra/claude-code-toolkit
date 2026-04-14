---
name: self-heal
description: Automated test-fix-verify loop. Discovers test commands from CLAUDE.md, runs tests, diagnoses failures, fixes code, and re-verifies. Works with any test framework.
argument-hint: [max-attempts] (default: 3)
allowed-tools: Read Glob Grep Bash Edit
---

## Step 1: Discover test command
Read CLAUDE.md. If not documented, scan package.json, pyproject.toml, Makefile, Cargo.toml, go.mod, dbt_project.yml.

## Step 2: Run tests
Execute the discovered command. Capture full output.

## Step 3: If all pass → report success and stop.

## Step 4: If tests fail — for each attempt (max $ARGUMENTS or 3):
1. Read the full error — trace it, don't guess
2. Identify root cause
3. Make the minimal fix
4. Re-run only the failing test
5. If passes, run full suite
6. If full suite passes → done

## Step 5: If max attempts reached → report what was tried, remaining errors, best hypothesis. Ask the user.

## When NOT to Use
- Tests have never passed (project setup may be broken — investigate first)
- Failure is clearly environmental (missing env var, service down, wrong runtime)
- You need to change test expectations because requirements changed (manual judgment needed)

## Common Rationalizations

| What the agent thinks | Why it's wrong |
|---|---|
| "I'll fix the test to match the new behavior" | Fix the code, not the test — unless requirements changed |
| "Let me refactor while I'm here" | One fix per attempt. Mixed changes = no signal |
| "This might self-resolve on rerun" | If it's flaky, one rerun confirms it. If not, it's real |
| "A bigger change will fix multiple issues" | Multiple changes = multiple hypotheses = impossible to debug |

## Red Flags
- Making changes without reading the full error first
- Editing test assertions to match broken code
- More than 3 files changed in a single fix attempt
- Continuing past max attempts without escalating

## Verification
- [ ] All previously passing tests still pass
- [ ] The specific failing test now passes
- [ ] No new failures introduced
- [ ] The fix addresses the root cause, not a symptom

## Rules
- Fix the code, not the tests (unless the test is clearly wrong)
- One fix per attempt
- Environmental failures → report, don't try to fix
