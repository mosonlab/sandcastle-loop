#!/usr/bin/env bash
# cleanup-all.sh [keep_branches_file]
# 整轮结束清理：移除 .worktrees/ 下所有不在 keep 列表的 worktree
# keep_branches_file 可选 — 每行一个 branch 名（保留它们）
# 注：从 sanitized dir 名反推 branch 时直接读 worktree HEAD（避免 _→/ 信息损失）
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

keep_file="${1:-}"
keep_set=""
if [ -n "$keep_file" ] && [ -f "$keep_file" ]; then
  keep_set=$(cat "$keep_file" | tr '\n' '|')
fi

[ -d .worktrees ] || { echo "OK"; exit 0; }

for wt in .worktrees/*/; do
  [ -d "$wt" ] || continue
  branch=$(git -C "$wt" branch --show-current 2>/dev/null || echo "")

  if [ -n "$branch" ] && [ -n "$keep_set" ] && printf "|%s|" "$keep_set" | grep -qF "|$branch|"; then
    continue
  fi
  git worktree remove "$wt" --force 2>/dev/null || true
done

git worktree prune 2>/dev/null || true
echo "OK"
