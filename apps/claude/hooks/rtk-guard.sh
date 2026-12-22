#!/usr/bin/env bash
# Event: PreToolUse (Bash). Wraps `rtk hook claude`.
# In auto mode, pass through: a rewritten command waits seconds instead of 0.4s, and returning
# RTK's "allow" instead would skip the auto mode safety check. Do NOT rewrite there again.
set -uo pipefail

input=$(cat) || exit 0
command -v rtk > /dev/null 2>&1 || exit 0
# No jq means the mode is unknown: emit nothing rather than auto-approve.
command -v jq > /dev/null 2>&1 || exit 0

mode=$(jq -r '.permission_mode // ""' <<< "$input" 2> /dev/null) || exit 0
[ "$mode" = "auto" ] && exit 0

rtk hook claude <<< "$input"
