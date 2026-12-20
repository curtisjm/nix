set -euo pipefail
test ! -e "$resources/evals"
export HOME="$TMPDIR/home"
mkdir -p "$HOME" "$TMPDIR/unrelated"
cd "$TMPDIR/unrelated"

tree="$HOME/.local/share/agents"
echo '{"mcpServers":{"asana":{"url":"https://example.invalid"}}}' > "$HOME/.claude.json"
mkdir -p "$HOME/.cursor"
echo '{"mcpServers":{"vercel":{"url":"https://example.invalid"}}}' > "$HOME/.cursor/mcp.json"
clients=(.claude/skills .codex/skills .gemini/config/skills)
for client in "${clients[@]}"; do
    mkdir -p "$HOME/$client/unmanaged"
    echo keep > "$HOME/$client/unmanaged/SKILL.md"
done

conflict="$HOME/.claude/skills/personal"
mkdir -p "$conflict"
echo mine > "$conflict/other"
if "$first/install" "$first" "" >log 2>&1; then
    echo "Home Manager accepted an unmanaged skill" >&2
    exit 1
fi
grep -F "$conflict" log
test "$(cat "$conflict/other")" = mine
test ! -e "$tree"
rm "$conflict/other"
rmdir "$conflict"

check_generation() {
    local revision=$1 generation=$2 client root
    local PATH="$generation/home-path/bin:$PATH"
    test "$(gate)" = "$revision"
    test "$(gate)" = "$("$tree/bin/gate")"
    test ! -e "$HOME/dev/skills"
    test ! -e "$HOME/.agents/skills/personal"
    test ! -e "$HOME/.grok/skills/personal"
    for client in "${clients[@]}"; do
        test "$(cat "$HOME/$client/unmanaged/SKILL.md")" = keep
    done
    for root in "$tree/skills" "${clients[@]/#/$HOME/}"; do
        test "$root/personal" -ef "$tree/skills/personal"
        test "$(tail -1 "$root/personal/SKILL.md")" = "$revision"
        test "$(cat "$root/personal/templates/example")" = "$revision"
        test ! -e "$root/sibling"
        if [[ $revision == first ]]; then
            test "$root/selected" -ef "$tree/skills/selected"
            grep -qx "name: selected" "$root/selected/SKILL.md"
            test "$(cat "$root/selected/references/example")" = "selected resource"
        else
            test ! -e "$root/selected"
            test ! -L "$root/selected"
        fi
    done
}

check_instructions() {
    local shared=$1 path global_instruction
    shift
    for path in .claude/CLAUDE.md .codex/AGENTS.md .gemini/GEMINI.md .grok/AGENTS.md; do
        if (( $# )); then
            printf '%s\n\n%s\n' "$shared" "$1" | cmp - "$HOME/$path"
            shift
        else
            printf '%s\n' "$shared" | cmp - "$HOME/$path"
        fi
    done
    test ! -e "$HOME/.gemini/AGENTS.md"
    test ! -e "$HOME/.gemini/config/AGENTS.md"
    test ! -e "$HOME/.gemini/config/GEMINI.md"
    global_instruction=$(grok inspect --json | jq -er '
        select([.mcpServers[] | select(.disabled | not) | .name] == ["linear"])
        | select([.mcpServers[] | select(.disabled) | .name] | sort == ["asana", "vercel"])
        | [.projectInstructions[] | select(.scope == "global" and (.disabled | not)) | .path]
        | select(length == 1) | .[0]
    ')
    test "$global_instruction" -ef "$HOME/.grok/AGENTS.md"
}

"$first/install" "$first" ""
check_generation first "$first"
check_instructions 'Use gate.'
grep -Fx 'Use gate.' "$tree/instructions/shared.md"
grep -Fx 'Find a template.' "$tree/definitions/locator/prompt.md"
grep -Fx 'Run the personal skill.' "$tree/WORKFLOW.md"
"$second/install" "$second" "$first"
check_generation second "$second"
test ! -e "$tree/WORKFLOW.md"
check_instructions fixture-shared-v2
"$claudeOnly/install" "$claudeOnly" "$second"
check_instructions fixture-shared-v2 fixture-claude-v1
"$allClients/install" "$allClients" "$claudeOnly"
check_instructions fixture-shared-v2 fixture-claude-v2 fixture-codex-v2 fixture-antigravity-v2 fixture-grok-v2
"$first/install" "$first" "$allClients"
check_generation first "$first"
check_instructions 'Use gate.'

"$resources/bin/check-skill" "$resources"/skills/*
for guide in WORKFLOW.md worker.md models.md; do
    test -s "$resources/$guide"
done
grep -Fq '~/.local/share/agents/models.md' "$resources/WORKFLOW.md"
for role in codebase-locator codebase-analyzer codebase-pattern-finder web-search-researcher comment-sicko; do
    prompt="definitions/$role/prompt.md"
    test -s "$resources/$prompt"
    grep -Fq "~/.local/share/agents/$prompt" "$resources/models.md" "$resources/skills/no-comments/SKILL.md"
done
mkdir -p sample/skills/example
cat >sample/skills/example/SKILL.md <<'SKILL'
---
name: mismatch
description: Test the checker.
---
[Missing](missing.md)
See `~/.local/share/agents/skills/unavailable/SKILL.md`.
SKILL
if "$resources/bin/check-skill" sample/skills/example >errors; then
    exit 1
fi
grep -F 'frontmatter name "mismatch"' errors
grep -F 'broken link "missing.md"' errors
grep -F 'references missing skill "unavailable"' errors

example=sample/skills/example
cat >"$example/SKILL.md" <<'SKILL'
---
name: example
description: |
  Check a titled link.
---
[Example](SKILL.md "Example")
SKILL
"$resources/bin/check-skill" "$example"

reject() {
    if "$resources/bin/check-skill" "$example" >errors 2>&1; then
        echo "Checker accepted $1" >&2
        exit 1
    fi
    grep -F "$1" errors
}

ln -s missing "$example/broken.md"
echo '[Another](missing.md)' >"$example/other.md"
reject broken.md
grep -F 'other.md: broken link "missing.md"' errors
rm "$example/broken.md" "$example/other.md"
printf '%s\n' --- 'name: example' 'description: |' --- >"$example/SKILL.md"
reject 'description is empty'
printf '%s\n' --- 'name: example' 'description: Text' >"$example/SKILL.md"
reject 'closing delimiter'
