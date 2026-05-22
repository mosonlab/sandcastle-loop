#!/usr/bin/env bash
# detect-toolchain.sh — 解析项目的 test / typecheck 命令（主线 Setup 阶段跑一次）
# 解析顺序：
#   1. docs/sandcastle-loop.json 或 .sandcastle/loop.json 声明（读到即停，docs/ 优先）
#   2. 生态标志文件自动识别（Node / Python / Rust / Go）
#   3. 都不命中 → 失败，引导用户在 loop.json 声明
# 输出契约：
#   成功 → 两行 "TEST_CMD=<cmd>" / "TYPECHECK_CMD=<cmd 或空>" 到 stdout + exit 0
#   失败 → "ERR\n<reason>" 到 stderr + exit 1
# 注意：TYPECHECK_CMD 允许为空（Python 无 mypy / Go 无类型检查工具等很常见）。
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

err() { printf "ERR\n%s\n" "$1" >&2; exit 1; }

test_cmd=""
typecheck_cmd=""

# 1. loop.json 声明（docs/ 先于 .sandcastle/，读到即停）
for f in docs/sandcastle-loop.json .sandcastle/loop.json; do
  if [ -f "$f" ]; then
    jq empty "$f" 2>/dev/null || err "$f 不是合法 JSON"
    test_cmd=$(jq -r '.test // ""' "$f")
    typecheck_cmd=$(jq -r '.typecheck // ""' "$f")
    break
  fi
done

# 2. 生态自动识别（仅当 loop.json 未给出 test 命令）
if [ -z "$test_cmd" ]; then
  if [ -f package.json ]; then
    jq -e '.scripts.test // empty' package.json >/dev/null 2>&1 \
      || err "package.json 无 'test' script — 在 .sandcastle/loop.json 声明 test 命令"
    test_cmd="npm run test"
    if jq -e '.scripts.typecheck // empty' package.json >/dev/null 2>&1; then
      typecheck_cmd="npm run typecheck"
    fi
  elif [ -f pyproject.toml ] || [ -f pytest.ini ] || [ -f setup.py ]; then
    test_cmd="pytest"
    if [ -f mypy.ini ]; then
      typecheck_cmd="mypy ."
    elif [ -f pyproject.toml ] && grep -q '\[tool\.mypy\]' pyproject.toml 2>/dev/null; then
      typecheck_cmd="mypy ."
    fi
  elif [ -f Cargo.toml ]; then
    test_cmd="cargo test"
    typecheck_cmd="cargo check"
  elif [ -f go.mod ]; then
    test_cmd="go test ./..."
    typecheck_cmd="go vet ./..."
  else
    err "无法识别项目 toolchain（无 package.json / pyproject.toml / Cargo.toml / go.mod）。
在 docs/sandcastle-loop.json 或 .sandcastle/loop.json 声明：{\"test\":\"...\",\"typecheck\":\"...\"}（typecheck 可省/留空）"
  fi
fi

[ -n "$test_cmd" ] || err "test 命令未解析出 — 在 .sandcastle/loop.json 声明 \"test\" 字段"

printf "TEST_CMD=%s\n" "$test_cmd"
printf "TYPECHECK_CMD=%s\n" "$typecheck_cmd"
