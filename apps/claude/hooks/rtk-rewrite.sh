#!/usr/bin/env bash
# Event: PreToolUse (Bash). Wraps `rtk hook claude`.
# Auto mode reviews a command before hooks run: a rewrite makes it answer "no verdict" and
# costs a resend. In auto mode, pass through; Claude writes the `rtk` form itself (CLAUDE.md).
set -uo pipefail

input=$(cat) || exit 0
command -v rtk > /dev/null 2>&1 || exit 0

if command -v jq > /dev/null 2>&1; then
    mode=$(jq -r '.permission_mode // ""' <<< "$input" 2> /dev/null) || mode=""
    [ "$mode" = "auto" ] && exit 0
fi

rtk hook claude <<< "$input"
