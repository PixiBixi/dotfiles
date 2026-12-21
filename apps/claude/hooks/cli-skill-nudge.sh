#!/usr/bin/env bash
# Event: PreToolUse, matcher Bash, filtered by the `if` of each settings.json entry.
# Names the skill that documents a CLI, so Claude loads it instead of probing with --help.
# Once per session and CLI: repeated on every call, it kept asking for a loaded skill.
set -uo pipefail

command -v jq > /dev/null 2>&1 || exit 0

input=$(cat) || exit 0
IFS=$'\t' read -r cli session < <(jq -r '[(.tool_input.command // "" | ltrimstr(" ") | split(" ")[0] // ""), (.session_id // "")] | @tsv' <<< "$input" 2> /dev/null)

case "${cli:-}" in
    gcx) skill="gcx" ;;
    jira) skill="equativ-jira / jira-cli" ;;
    confluence) skill="confluence" ;;
    *) exit 0 ;;
esac

# No usable session id or state dir: nudge anyway, a repeat is better than a miss.
if [[ "${session:-}" =~ ^[A-Za-z0-9-]+$ ]]; then
    dir="${TMPDIR:-/tmp}/claude-cli-skill-nudge"
    marker="$dir/$session.$cli"
    [ -e "$marker" ] && exit 0
    mkdir -p "$dir" 2> /dev/null && : > "$marker" 2> /dev/null
fi

jq -nc --arg s "$skill" '{hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: "Load the \($s) skill before driving this CLI if it is not loaded yet; do not probe with --help."}}'
exit 0
