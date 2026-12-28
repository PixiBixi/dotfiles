#!/usr/bin/env bash
# Event: PreToolUse, matcher Bash, filtered by the `if` of each settings.json entry.
# Names the skill that documents a CLI, so Claude loads it instead of probing with --help.
# Once per session and CLI: repeated on every call, it kept asking for a loaded skill.
set -uo pipefail

command -v jq > /dev/null 2>&1 || exit 0

input=$(cat) || exit 0
IFS=$'\t' read -r cli session < <(jq -r '[(.tool_input.command // "" | ltrimstr(" ") | split(" ")[0] // ""), (.session_id // "")] | @tsv' <<< "$input" 2> /dev/null)

# MR threads are read with a long `glab api` call, often after variable lines: match the whole command.
if jq -e '.tool_input.command // "" | test("glab api[^\n]*discussions")' <<< "$input" > /dev/null 2>&1; then
    cli="glab-discussions"
fi

case "${cli:-}" in
    gcx) skill="gcx" ;;
    jira) skill="equativ-jira / jira-cli" ;;
    confluence) skill="confluence" ;;
    glab-discussions) skill="addressing-gitlab-review-comments" ;;
    *) exit 0 ;;
esac

# No usable session id or state dir: nudge anyway, a repeat is better than a miss.
if [[ "${session:-}" =~ ^[A-Za-z0-9-]+$ ]]; then
    dir="${TMPDIR:-/tmp}/claude-cli-skill-nudge"
    marker="$dir/$session.$cli"
    [ -e "$marker" ] && exit 0
    mkdir -p "$dir" 2> /dev/null && : > "$marker" 2> /dev/null
fi

msg="Load the $skill skill before driving this CLI if it is not loaded yet; do not probe with --help."
if [ "$cli" = "glab-discussions" ]; then
    msg="Handling the review comments (human or bot) of the user's own MR: load the $skill skill now if it is not loaded yet. It covers the reply, the resolve and the new review request, which are yours to do. Ignore this when reviewing someone else's MR."
fi

jq -nc --arg m "$msg" '{hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: $m}}'
exit 0
