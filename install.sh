#!/usr/bin/env bash
# 把 sandcastle-loop skill + 4 个 subagent 安装到 ~/.claude/
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${HOME}/.claude"

mkdir -p "${CLAUDE_DIR}/skills" "${CLAUDE_DIR}/agents"

echo "→ skill  → ${CLAUDE_DIR}/skills/sandcastle-loop"
rm -rf "${CLAUDE_DIR}/skills/sandcastle-loop"
cp -R "${REPO_DIR}/skills/sandcastle-loop" "${CLAUDE_DIR}/skills/"

echo "→ agents → ${CLAUDE_DIR}/agents/ (4 个 subagent)"
cp "${REPO_DIR}"/agents/sandcastle-*.md "${CLAUDE_DIR}/agents/"

echo "✓ 安装完成。重启 Claude Code 后用 /sandcastle-loop 触发。"
