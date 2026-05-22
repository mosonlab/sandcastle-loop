#!/usr/bin/env bash
# cleanup-worktree.sh <branch>
# 统一 remove — 删 worktree + 删 branch。fail fast：失败 issue 由 state.sh add-fail 排除本轮，下轮 init 后重派。
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

err() { printf "ERR\n%s\n" "$1"; exit 1; }

[ $# -eq 1 ] || err "Usage: cleanup-worktree.sh <branch>"
branch="$1"
sanitized="${branch//\//_}"
target=".worktrees/${sanitized}/"

git worktree remove "$target" --force 2>/dev/null || true
git branch -D "$branch" 2>/dev/null || true
echo "OK"
