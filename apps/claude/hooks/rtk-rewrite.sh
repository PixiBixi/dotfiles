#!/usr/bin/env bash
# Event: PreToolUse (Bash). Wraps `rtk hook claude`.
# In auto mode, keep the rewrite but drop RTK's "allow": a settings hook approval skips the
# auto mode safety check for every Bash command. Never return the raw `rtk hook claude` output.
set -uo pipefail

input=$(cat) || exit 0
command -v rtk > /dev/null 2>&1 || exit 0

out=$(rtk hook claude <<< "$input") || exit 0
[ -n "$out" ] || exit 0

mode=""
if command -v jq > /dev/null 2>&1; then
    mode=$(jq -r '.permission_mode // ""' <<< "$input" 2> /dev/null) || mode=""
fi

if [ "$mode" = "auto" ]; then
    # No jq means we cannot strip the approval: emit nothing rather than auto-approve.
    command -v jq > /dev/null 2>&1 || exit 0
    jq -c 'del(.hookSpecificOutput.permissionDecision, .hookSpecificOutput.permissionDecisionReason)' <<< "$out" 2> /dev/null || exit 0
else
    printf '%s\n' "$out"
fi
