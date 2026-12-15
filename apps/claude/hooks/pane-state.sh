#!/usr/bin/env bash
# Publishes this session's state (running, waiting, idle) per WezTerm pane, for the status bar
# of config/.wezterm.lua. Usage: pane-state.sh <running|waiting|idle|end>. Never blocks a session.
set -uo pipefail

state="${1:-}"
pane="${WEZTERM_PANE:-}"
[[ -n "$pane" && -n "$state" ]] || exit 0

dir="${HOME}/.local/state/claude-panes"
file="${dir}/${pane}.json"
mkdir -p "$dir" || exit 0

input="$(cat)"

if [[ "$state" == "end" ]]; then
    rm -f "$file"
    exit 0
fi

# A Notification only means waiting when it asks for something, not for the idle reminder.
if [[ "$state" == "notify" ]]; then
    message="$(jq -r '.message // ""' <<< "$input" 2> /dev/null)"
    shopt -s nocasematch
    [[ "$message" =~ permission|approval|needs\ your ]] || exit 0
    state="waiting"
fi

tmp="$(mktemp "${dir}/.${pane}.XXXXXX")" || exit 0
jq -c --arg state "$state" --argjson ts "$(date +%s)" \
    '{state: $state, ts: $ts, session: (.session_id // ""), cwd: (.cwd // "")}' \
    <<< "$input" > "$tmp" 2> /dev/null && mv -f "$tmp" "$file" || rm -f "$tmp"
exit 0
