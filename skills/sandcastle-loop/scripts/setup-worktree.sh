#!/usr/bin/env bash
# setup-worktree.sh <branch>
# 创建 .worktrees/<sanitized>/ + 复制 node_modules
# 输出：成功 → "OK\n<path>"；失败 → "ERR\n<reason>" + exit 1
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

err() { printf "ERR\n%s\n" "$1"; exit 1; }

[ $# -eq 1 ] || err "Usage: setup-worktree.sh <branch>"
branch="$1"
sanitized="${branch//\//_}"
target=".worktrees/${sanitized}/"

# 检测 stale worktree — 含未合 commit 直接 ERR，不静默 force delete 用户半成品
if [ -d "$target" ]; then
  uncommitted=$(git -C "$target" rev-list main..HEAD --count 2>/dev/null || echo "0")
  if [ "$uncommitted" != "0" ]; then
    err "Worktree $target has $uncommitted unmerged commit(s). Manual cleanup: bash scripts/cleanup-worktree.sh \"$branch\""
  fi
  git worktree remove "$target" --force 2>/dev/null || true
fi

# 检测 stale branch — 含未合 commit 直接 ERR
if git rev-parse --verify "$branch" >/dev/null 2>&1; then
  branch_commits=$(git rev-list "main..$branch" --count 2>/dev/null || echo "0")
  if [ "$branch_commits" != "0" ]; then
    err "Branch $branch has $branch_commits unmerged commit(s). Manual cleanup: git branch -D \"$branch\" (确认删)"
  fi
  git branch -D "$branch" 2>/dev/null || true
fi

git worktree add -b "$branch" "$target" main >/dev/null 2>&1 \
  || err "git worktree add failed for $branch"

if [ -d node_modules ]; then
  cp -R node_modules "$target/" 2>/dev/null || true
fi

printf "OK\n%s\n" "$target"
