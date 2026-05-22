#!/usr/bin/env bash
# state.sh init                  — 重置 .worktrees/.state.json（每次新 run 必跑）
# state.sh add-fail <issue-num>  — 标记某 issue 本轮 fail（同轮 plan 排除，下轮 init 后重新可派）
# state.sh list-fails            — 输出 fail issue numbers，每行一个
# state.sh reset-fails           — 清空 fail 列表（等价于 init，保留作语义别名）
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

err() { printf "ERR\n%s\n" "$1"; exit 1; }

state_dir=".worktrees"
state_file="$state_dir/.state.json"
mkdir -p "$state_dir"
[ -f "$state_file" ] || echo '{"failed_issues":[]}' > "$state_file"

cmd="${1:-}"
case "$cmd" in
  init|reset-fails)
    echo '{"failed_issues":[]}' > "$state_file"
    echo "OK"
    ;;
  add-fail)
    [ $# -eq 2 ] || err "Usage: state.sh add-fail <number>"
    n="$2"
    tmp="$state_file.tmp"
    jq --argjson n "$n" '.failed_issues |= (. + [$n] | unique)' "$state_file" > "$tmp"
    mv "$tmp" "$state_file"
    echo "OK"
    ;;
  list-fails)
    jq -r '.failed_issues[]?' "$state_file" 2>/dev/null || true
    ;;
  *)
    err "Unknown command: ${cmd:-<empty>}"
    ;;
esac
