#!/usr/bin/env bash
# Event: PreToolUse, matcher Bash, filtered by the `if` of each settings.json entry.
# Names the skill that documents a CLI, so Claude loads it instead of probing with --help.
set -uo pipefail

command -v jq > /dev/null 2>&1 || exit 0

jq -c '(.tool_input.command // "" | ltrimstr(" ") | split(" ")[0] // "") as $c
    | {gcx: "gcx", jira: "equativ-jira / jira-cli", confluence: "confluence"}[$c] // empty
    | {hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: "Load the \(.) skill before driving this CLI if it is not loaded yet; do not probe with --help."}}' 2> /dev/null
exit 0
