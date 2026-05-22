#!/usr/bin/env bash
# build-prompt.sh — 把 template 文件里 {{KEY}} 占位符替换为 value，写到临时文件，echo 文件路径
#
# 用法：
#   bash build-prompt.sh <template-path> KEY=VAL [KEY=@file:path] ...
#
# VALUE 形式：
#   - 字面量：KEY=foo
#   - 文件内容：KEY=@file:/tmp/x.json
#
# KEY 必须匹配 ^[A-Z_][A-Z0-9_]*$（防 regex meta 字符注入）。
#
# 输出契约：成功 → exit 0 + 单行临时文件路径到 stdout（caller 用 Read 读全文）
# 失败 → exit 1 + "ERR\n<reason>" 到 stderr
#
# 替换走 python3 的 str.replace（纯字面量，非 regex），value 含 \1 / & / $ 等元字符均安全。

set -euo pipefail

if [ $# -lt 1 ]; then
  printf "ERR\nusage: build-prompt.sh <template-path> KEY=VAL ...\n" >&2
  exit 1
fi

TEMPLATE="$1"; shift
[ -f "$TEMPLATE" ] || { printf "ERR\ntemplate not found: %s\n" "$TEMPLATE" >&2; exit 1; }

OUT=$(mktemp /tmp/sandcastle-prompt.XXXXXXXX)

python3 - "$TEMPLATE" "$OUT" "$@" <<'PY'
import sys, re, os

template_path = sys.argv[1]
out_path = sys.argv[2]
pairs = sys.argv[3:]

KEY_RE = re.compile(r'^[A-Z_][A-Z0-9_]*$')
PLACEHOLDER_RE = re.compile(r'\{\{[A-Z_][A-Z0-9_]*\}\}')

with open(template_path, 'r', encoding='utf-8') as f:
    text = f.read()

for kv in pairs:
    if '=' not in kv:
        sys.stderr.write(f"ERR\nbad pair (missing '='): {kv}\n"); sys.exit(1)
    key, val = kv.split('=', 1)
    if not KEY_RE.match(key):
        sys.stderr.write(f"ERR\nbad key (must match ^[A-Z_][A-Z0-9_]*$): {key}\n"); sys.exit(1)
    if val.startswith('@file:'):
        path = val[len('@file:'):]
        if not os.path.isfile(path):
            sys.stderr.write(f"ERR\nvalue file not found: {path}\n"); sys.exit(1)
        with open(path, 'r', encoding='utf-8') as f:
            val = f.read()
    text = text.replace('{{' + key + '}}', val)

remaining = sorted(set(PLACEHOLDER_RE.findall(text)))
if remaining:
    sys.stderr.write(f"WARN unreplaced placeholders: {remaining}\n")

with open(out_path, 'w', encoding='utf-8') as f:
    f.write(text)
PY

echo "$OUT"
