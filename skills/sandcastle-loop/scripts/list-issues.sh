#!/usr/bin/env bash
# list-issues.sh — 拉所有 open issues + 截断 body / 优先保留 Agent Brief
# 内置 gh api retry 3 次（GraphQL EOF / network blip 等暂时失败）
# 排除：本轮 fail（state.sh）+ do-not-agent label
# ⛔ NEVER 加 closed issue 过滤 — planner 靠"上游 close → 自然消失"推 unblocked
# 输出：JSON 数组 · 字段 number / title / labels / body (≤500 chars) / agent_brief (可能为 null)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

state_file=".worktrees/.state.json"
exclude_list="[]"
if [ -f "$state_file" ]; then
  # 本轮 fail 排除
  exclude_list=$(jq -c '(.failed_issues // [])' "$state_file")
fi

# retry up to 3 次（gh api graphql 偶发 EOF）
attempt=0
max_attempts=3
raw=""
last_err=""
while [ $attempt -lt $max_attempts ]; do
  if raw=$(gh issue list --state open --limit 100 \
        --json number,title,body,labels,comments 2>/dev/null); then
    if echo "$raw" | jq empty 2>/dev/null; then
      break
    fi
    last_err="invalid JSON returned"
    raw=""
  else
    last_err="gh exit $?"
  fi
  attempt=$((attempt + 1))
  [ $attempt -lt $max_attempts ] && sleep $((attempt * 2))   # 2s, 4s
done

if [ -z "$raw" ]; then
  printf "ERR\nlist-issues: gh api %d 次重试仍失败 (%s)\n" "$max_attempts" "$last_err" >&2
  exit 1
fi

echo "$raw" | jq --argjson excl "$exclude_list" '
  [.[]
   | select(.number as $n | $excl | index($n) | not)
   | select((.labels | map(.name) | any(. == "do-not-agent")) | not)
   | {
       number,
       title,
       labels: [.labels[].name],
       body: ((.body // "") | .[:500]),
       agent_brief: ([.comments[].body | select(contains("## Agent Brief"))] | last // null)
     }]
'
