#!/usr/bin/env bash
# check-commits.sh <branch>
# 输出：commit 数（数字，单行）。worktree 不存在 → 0；rev-list fail → retry once + 真 error 写 stderr
# 去掉 2>/dev/null swallow，retry once 防 worktree 刚写入的瞬时 ref 不可见
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

[ $# -eq 1 ] || { echo "0"; exit 0; }
branch="$1"
sanitized="${branch//\//_}"
target=".worktrees/${sanitized}/"

[ -d "$target" ] || { echo "0"; exit 0; }

# 第 1 次：保留 stderr 到 attempt 变量便于诊断
if ! attempt=$(git -C "$target" rev-list main..HEAD --count 2>&1); then
  sleep 0.2
  if ! attempt=$(git -C "$target" rev-list main..HEAD --count 2>&1); then
    echo "check-commits: rev-list failed twice for $branch (last: $attempt)" >&2
    echo "0"
    exit 0
  fi
fi

# 数字校验 — 防 git 偶发输出非数字（fatal warning 等）逃逸成 false 0
if [[ "$attempt" =~ ^[0-9]+$ ]]; then
  echo "$attempt"
else
  echo "check-commits: rev-list returned non-numeric for $branch: $attempt" >&2
  echo "0"
fi
