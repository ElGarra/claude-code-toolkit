---
name: review-models
description: Full data model review — SQL quality, performance, and lineage in parallel. Data-specific skill.
allowed-tools: Read Glob Grep Bash Agent
---

## Step 1: Find changed .sql and .yml files via git diff.

## Step 2: Spawn in parallel
1. **data-reviewer**: "Review SQL quality: [files]"
2. **query-optimizer**: "Analyze performance: [files]"
3. **lineage-analyzer**: "Verify dependencies: [models]"

## Step 3: Synthesize into unified report (critical → high → medium → low).

## Step 4: Offer to fix critical issues.
