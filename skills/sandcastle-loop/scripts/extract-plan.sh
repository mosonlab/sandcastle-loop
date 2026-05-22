#!/usr/bin/env bash
# extract-plan.sh <planner-response-file>
# 从 planner 响应中提取 + 校验 <plan>JSON</plan>（对标 sandcastle Output.object：tag 提取 + schema 校验）
# 成功 → 规范化 JSON 到 stdout + exit 0
# 失败 → "ERR\n<reason>" 到 stderr + exit 1
set -euo pipefail

[ $# -eq 1 ] || { printf "ERR\nusage: extract-plan.sh <planner-response-file>\n" >&2; exit 1; }
[ -f "$1" ] || { printf "ERR\nresponse file not found: %s\n" "$1" >&2; exit 1; }

python3 - "$1" <<'PY'
import sys, re, json

with open(sys.argv[1], 'r', encoding='utf-8') as f:
    text = f.read()

opens = text.count('<plan>')
if opens != 1:
    sys.stderr.write(f"ERR\n<plan> 起始 tag 出现 {opens} 次（应恰好 1 次）\n")
    sys.exit(1)

m = re.search(r'<plan>([\s\S]*?)</plan>', text)
if not m:
    sys.stderr.write("ERR\n找到 <plan> 但缺配对的 </plan>\n")
    sys.exit(1)

try:
    plan = json.loads(m.group(1).strip())
except json.JSONDecodeError as e:
    sys.stderr.write(f"ERR\n<plan> 内 JSON 解析失败: {e}\n")
    sys.exit(1)

if not isinstance(plan, dict) or 'issues' not in plan:
    sys.stderr.write('ERR\nplan 顶层必须是 {"issues": [...]}\n')
    sys.exit(1)

issues = plan['issues']
if not isinstance(issues, list):
    sys.stderr.write("ERR\nplan.issues 必须是数组\n")
    sys.exit(1)

branch_re = re.compile(r'^sandcastle/issue-')
for i, it in enumerate(issues):
    if not isinstance(it, dict):
        sys.stderr.write(f"ERR\nissues[{i}] 不是对象\n")
        sys.exit(1)
    n = it.get('number')
    if not isinstance(n, int) or isinstance(n, bool) or n <= 0:
        sys.stderr.write(f"ERR\nissues[{i}].number 必须是正整数（得到 {n!r}）\n")
        sys.exit(1)
    t = it.get('title')
    if not isinstance(t, str) or not t.strip():
        sys.stderr.write(f"ERR\nissues[{i}].title 必须是非空字符串\n")
        sys.exit(1)
    b = it.get('branch')
    if not isinstance(b, str) or not branch_re.match(b):
        sys.stderr.write(f"ERR\nissues[{i}].branch 必须匹配 ^sandcastle/issue-（得到 {b!r}）\n")
        sys.exit(1)

# 规范化输出（只保留三字段，丢弃 planner 多塞的字段）
out = {'issues': [{'number': it['number'], 'title': it['title'], 'branch': it['branch']}
                  for it in issues]}
print(json.dumps(out, ensure_ascii=False))
PY
