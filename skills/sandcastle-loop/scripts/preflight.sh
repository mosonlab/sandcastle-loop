#!/usr/bin/env bash
# preflight.sh — 跑 sandcastle-loop 前的环境/状态检查
# 输出契约：成功 → exit 0 + "OK"；失败 → exit 1 + "ERR\n<reason>"
set -euo pipefail

err() { printf "ERR\n%s\n" "$1"; exit 1; }

# 1. 在 git repo
git rev-parse --git-dir >/dev/null 2>&1 || err "Not in a git repo"

# 2. 强制切到 repo root（防 cwd 在子目录导致 .worktrees/ 创错地方）
cd "$(git rev-parse --show-toplevel)"

# 3. 在 main 分支
branch=$(git branch --show-current)
[ "$branch" = "main" ] || err "Not on main (current: $branch)"

# 4. 工作树干净（忽略 .worktrees/ 残留）
dirty=$(git status --porcelain | grep -v -E "^\?\? \.worktrees/" || true)
[ -z "$dirty" ] || err "Working tree dirty:\n$dirty"

# 5. gh / jq 可用
command -v gh >/dev/null 2>&1 || err "gh not installed"
command -v jq >/dev/null 2>&1 || err "jq not installed"

# 6. toolchain 可解析（test 命令必须解析得出 + 首个 token 在 PATH；typecheck 可空）
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
toolchain=$(bash "$SCRIPTS_DIR/detect-toolchain.sh" 2>&1) || err "toolchain 解析失败:
$toolchain"
test_bin=$(printf '%s\n' "$toolchain" | grep '^TEST_CMD=' | cut -d= -f2- | awk '{print $1}')
command -v "$test_bin" >/dev/null 2>&1 || err "test 命令 '$test_bin' 不在 PATH（装对应工具或改 loop.json）"
typecheck_bin=$(printf '%s\n' "$toolchain" | grep '^TYPECHECK_CMD=' | cut -d= -f2- | awk '{print $1}')
if [ -n "$typecheck_bin" ]; then
  command -v "$typecheck_bin" >/dev/null 2>&1 || err "typecheck 命令 '$typecheck_bin' 不在 PATH（装对应工具或改 loop.json）"
fi

# 7. .worktrees/ 目录存在 + .gitignore 已配（不偷改主仓 — 缺失直接报错引导用户修）
mkdir -p .worktrees/
if [ ! -f .gitignore ] || ! grep -qE "^/?\.worktrees/?$" .gitignore; then
  err ".gitignore missing '/.worktrees/' entry. Fix manually first:
  echo '/.worktrees/' >> .gitignore && git add .gitignore && git commit -m 'chore: ignore sandcastle-loop worktrees'"
fi

echo "OK"
