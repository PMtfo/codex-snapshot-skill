#!/usr/bin/env bash
# Exercise only throw-away host directories.
set -euo pipefail
cd "$(dirname "$0")"
sandbox="$(mktemp -d)"
trap 'rm -rf "$sandbox"' EXIT
export HOME="$sandbox"
mkdir -p "$HOME/.claude/skills" "$HOME/.codex/skills/codex-snapshot" "$HOME/other"
ln -s "$HOME/other" "$HOME/.claude/skills/ccc-syn-skill"
touch "$HOME/.codex/skills/codex-snapshot/existing"
bash install.sh --dry-run >/dev/null
test ! -e "$HOME/.cursor"
bash install.sh >/dev/null
bash install.sh >/dev/null
test -f "$HOME/.codex/skills/codex-snapshot/existing"
test "$(readlink "$HOME/.claude/skills/ccc-syn-skill")" = "$HOME/other"
test -f "$HOME/.cursor/agent-shared/skills/codex-snapshot/SKILL.md"
bash uninstall.sh >/dev/null
test ! -L "$HOME/.cursor/agent-shared/skills/codex-snapshot"
test -L "$HOME/.claude/skills/ccc-syn-skill"
test -f "$HOME/.codex/skills/codex-snapshot/existing"
echo 'Link scope and repeated install passed'
