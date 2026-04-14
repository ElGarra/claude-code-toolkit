#!/bin/bash
# Post-edit hook: auto-format after file writes
# Dispatches by file extension — enable/disable formatters per language.
#
# /init enables the right formatters for your stack automatically.
# To manually enable: uncomment the relevant block below.
#
# Receives JSON on stdin. Exit 0 = success, 1 = warning, 2 = block.

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [ -z "$FILE_PATH" ]; then
  exit 0
fi

EXT="${FILE_PATH##*.}"

# ── JavaScript / TypeScript ──────────────────────────────────
if [[ "$EXT" =~ ^(js|jsx|ts|tsx|mjs|cjs)$ ]]; then
  # prettier:
  # npx prettier --write "$FILE_PATH" 2>/dev/null
  # eslint:
  # npx eslint --fix "$FILE_PATH" 2>/dev/null
  # biome:
  # npx biome check --fix "$FILE_PATH" 2>/dev/null
  :
fi

# ── Python ───────────────────────────────────────────────────
if [[ "$EXT" == "py" ]]; then
  # ruff:
  # ruff format "$FILE_PATH" 2>/dev/null
  # ruff check --fix "$FILE_PATH" 2>/dev/null
  # black:
  # black "$FILE_PATH" 2>/dev/null
  :
fi

# ── SQL ──────────────────────────────────────────────────────
if [[ "$EXT" == "sql" ]]; then
  # sqlfluff:
  # sqlfluff fix "$FILE_PATH" --force 2>/dev/null
  # sqlfmt:
  # sqlfmt "$FILE_PATH" 2>/dev/null
  :
fi

# ── Go ───────────────────────────────────────────────────────
if [[ "$EXT" == "go" ]]; then
  # gofmt -w "$FILE_PATH" 2>/dev/null
  # goimports -w "$FILE_PATH" 2>/dev/null
  :
fi

# ── Rust ─────────────────────────────────────────────────────
if [[ "$EXT" == "rs" ]]; then
  # rustfmt "$FILE_PATH" 2>/dev/null
  :
fi

# ── YAML ─────────────────────────────────────────────────────
if [[ "$EXT" =~ ^(yml|yaml)$ ]]; then
  # npx prettier --write "$FILE_PATH" 2>/dev/null
  :
fi

# ── JSON ─────────────────────────────────────────────────────
if [[ "$EXT" == "json" ]]; then
  # npx prettier --write "$FILE_PATH" 2>/dev/null
  :
fi

exit 0
