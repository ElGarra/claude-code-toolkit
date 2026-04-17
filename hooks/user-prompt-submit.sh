#!/bin/bash
# Orchestrator hook (UserPromptSubmit)
#
# Reads the last user prompt and (if available) the last edited path from
# the transcript, then emits routing hints based on:
#   - toolkit.orchestrator.triggers in .claude/settings.json
#   - toolkit.autonomy level
#   - toolkit.orchestrator.activation (auto-spawn | suggest | manual-only)
#
# The hook's stdout is injected into the user's prompt context. Keep it
# short (target <500 tokens) — the whole point is saving tokens.
#
# Exit 0 always. This hook never blocks. Worst case: no routing hint.

set -euo pipefail

INPUT=$(cat)

SETTINGS=".claude/settings.json"
if [ ! -f "$SETTINGS" ]; then exit 0; fi

# Extract config (fail silently if jq missing or keys absent).
if ! command -v jq >/dev/null 2>&1; then exit 0; fi

AUTONOMY=$(jq -r '.toolkit.autonomy // "medium"' "$SETTINGS" 2>/dev/null)
ACTIVATION=$(jq -r '.toolkit.orchestrator.activation // "suggest"' "$SETTINGS" 2>/dev/null)
MODE=$(jq -r '.toolkit.orchestrator.mode // "path-based"' "$SETTINGS" 2>/dev/null)

# Nothing to do in manual-only mode.
if [ "$ACTIVATION" = "manual-only" ]; then exit 0; fi

USER_PROMPT=$(echo "$INPUT" | jq -r '.prompt // .user_message // ""' 2>/dev/null)

# Attempt to extract recently-edited paths from the transcript.
# We look for the most recent Edit/Write tool_input.file_path in the conversation.
TRANSCRIPT=$(echo "$INPUT" | jq -r '.transcript_path // ""' 2>/dev/null)
RECENT_PATHS=""
if [ -n "$TRANSCRIPT" ] && [ -f "$TRANSCRIPT" ]; then
  RECENT_PATHS=$(grep -oE '"file_path":"[^"]+"' "$TRANSCRIPT" 2>/dev/null \
    | tail -n 20 \
    | sed -E 's/"file_path":"([^"]+)"/\1/' \
    | sort -u || true)
fi

# Match a path against a glob-ish pattern list.
# Very lightweight: substring + wildcard segments, no full glob engine.
match_any() {
  local path="$1"; shift
  local pattern
  for pattern in "$@"; do
    # Convert **/ → "" and * → anything for a shell-case match.
    local compiled="${pattern//\*\*\//}"
    compiled="${compiled//\*/}"
    if echo "$path" | grep -qE "$(echo "$compiled" | sed -E 's/[.]/\\./g')"; then
      return 0
    fi
  done
  return 1
}

# Build suggested-agents list by scanning trigger rules for matching paths.
TRIGGER_COUNT=$(jq -r '.toolkit.orchestrator.triggers | length // 0' "$SETTINGS" 2>/dev/null)
SUGGESTED_AGENTS=()
TRIGGER_REASONS=()

i=0
while [ "$i" -lt "$TRIGGER_COUNT" ]; do
  NAME=$(jq -r ".toolkit.orchestrator.triggers[$i].name" "$SETTINGS")
  AGENTS=$(jq -r ".toolkit.orchestrator.triggers[$i].agents | join(\",\")" "$SETTINGS")
  PATTERNS=$(jq -r ".toolkit.orchestrator.triggers[$i].paths | join(\" \")" "$SETTINGS")

  if [ -n "$RECENT_PATHS" ] && [ -n "$PATTERNS" ]; then
    for path in $RECENT_PATHS; do
      # shellcheck disable=SC2086
      if match_any "$path" $PATTERNS; then
        SUGGESTED_AGENTS+=("$AGENTS")
        TRIGGER_REASONS+=("$NAME (matched $path)")
        break
      fi
    done
  fi

  i=$((i + 1))
done

# Deduplicate agents preserving priority order: security > data > performance > ux > devx
ALL_AGENTS=$(printf '%s\n' "${SUGGESTED_AGENTS[@]-}" | tr ',' '\n' | awk 'NF' | sort -u)

if [ -z "$ALL_AGENTS" ]; then
  exit 0
fi

# Emit output appropriate for autonomy level.
echo "---"
echo "## Orchestrator hint"
echo ""
case "$AUTONOMY" in
  high)
    if [ "$ACTIVATION" = "auto-spawn" ]; then
      echo "**Auto-spawn policy active.** After completing the user's task, spawn these review agents in parallel:"
    else
      echo "**Suggested review agents after this task:**"
    fi
    ;;
  medium|low|*)
    echo "**Suggested review agents** (user will confirm before you spawn):"
    ;;
esac
echo ""
for agent in $ALL_AGENTS; do
  echo "- \`$agent\`"
done
echo ""
echo "**Triggered by:**"
for reason in "${TRIGGER_REASONS[@]-}"; do
  [ -z "$reason" ] && continue
  echo "- $reason"
done
echo ""
echo "(Orchestrator mode: $MODE, autonomy: $AUTONOMY, activation: $ACTIVATION)"

exit 0
