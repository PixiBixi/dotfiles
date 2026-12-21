#!/usr/bin/env bash
# Reinstall every skill of packages/skillfish.json from its upstream head.
# `skillfish update` reports nothing outdated for manifest-installed skills, so
# each entry is re-added by name instead. Never pass `--path .`: skillfish then
# takes "." as the skill name and overwrites the whole skills directory.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="${SCRIPT_DIR}/../packages/skillfish.json"

[[ -s "$MANIFEST" ]] || {
    echo "error: ${MANIFEST} is missing or empty" >&2
    exit 1
}

mapfile -t entries < <(jq -r '.skills[]' "$MANIFEST")
((${#entries[@]} > 0)) || {
    echo "error: no skills listed in ${MANIFEST}" >&2
    exit 1
}

failed=()
for entry in "${entries[@]}"; do
    # Entry is owner/repo[/path/to/skill]; the skill name is its last segment.
    IFS=/ read -r owner repo path <<< "$entry"
    name="${entry##*/}"
    if [[ -z "$owner" || -z "$repo" || -z "$name" || "$name" == "." ]]; then
        echo "error: cannot parse manifest entry '${entry}'" >&2
        failed+=("$entry")
        continue
    fi

    args=("${owner}/${repo}" "$name" --global --force --yes)
    [[ -n "$path" ]] && args+=(--path "$path")

    # </dev/null: npx would otherwise read the loop's stdin.
    if npx -y skillfish@latest add "${args[@]}" < /dev/null > /dev/null 2>&1 \
        && [[ -f "${HOME}/.claude/skills/${name}/SKILL.md" ]]; then
        echo "ok      ${name}"
    else
        echo "FAILED  ${name} (${entry})" >&2
        failed+=("$entry")
    fi
done

if ((${#failed[@]} > 0)); then
    echo "error: ${#failed[@]} skill(s) not updated: ${failed[*]}" >&2
    exit 1
fi
