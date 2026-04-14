#!/bin/bash
# Pre-bash hook: guardrails against dangerous commands
# /init adds stack-specific patterns automatically.
#
# Exit 0 = allow, exit 2 = block with reason.

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)

if [ -z "$COMMAND" ]; then
  exit 0
fi

# ── ALWAYS BLOCKED (universal) ───────────────────────────────
DANGEROUS_PATTERNS=(
  "rm -rf /"
  "rm -rf ~"
  "rm -rf \$HOME"
  ":(){ :|:& };:"
  "mkfs"
  "dd if="
  "> /dev/sda"
  "chmod -R 777 /"
  "curl.*|.*sh"
  "wget.*|.*sh"
)

for pattern in "${DANGEROUS_PATTERNS[@]}"; do
  if echo "$COMMAND" | grep -qE "$pattern"; then
    echo "{\"hookSpecificOutput\":{\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"Blocked dangerous command: $pattern\"}}"
    exit 2
  fi
done

# ── ALWAYS WARNED (non-blocking) ─────────────────────────────
WARN_PATTERNS=(
  "push.*main"
  "push.*master"
  "push.*production"
  "force push"
  "--force"
)

# ── DATA-SPECIFIC BLOCKS (enabled by /init if data tools detected) ──
# DROP DATABASE:
# if echo "$COMMAND" | grep -qiE "DROP DATABASE"; then
#   echo "{\"hookSpecificOutput\":{\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"Blocked: DROP DATABASE\"}}"
#   exit 2
# fi

# ── DATA-SPECIFIC WARNS ─────────────────────────────────────
# if echo "$COMMAND" | grep -qiE "full-refresh|DROP TABLE|--target.*prod"; then
#   echo "{\"hookSpecificOutput\":{\"decision\":\"warn\",\"reason\":\"Production data command detected\"}}"
# fi

# ── DEPLOYMENT WARNS (enabled by /init if CI detected) ──────
# if echo "$COMMAND" | grep -qiE "deploy|publish"; then
#   echo "{\"hookSpecificOutput\":{\"decision\":\"warn\",\"reason\":\"Deployment command detected\"}}"
# fi

for pattern in "${WARN_PATTERNS[@]}"; do
  if echo "$COMMAND" | grep -qiE "$pattern"; then
    echo "{\"hookSpecificOutput\":{\"decision\":\"warn\",\"reason\":\"Potentially risky: $pattern\"}}"
    exit 0
  fi
done

exit 0
