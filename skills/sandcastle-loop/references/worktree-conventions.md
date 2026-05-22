# Git Worktree 约定

## 路径

- Base: `<repo-root>/.worktrees/`
- Per-branch: `.worktrees/<sanitized-branch>/`
  - `sanitized` = branch 名里 `/` → `_`（避免嵌套目录）
  - 例：`sandcastle/issue-152-foo` → `.worktrees/sandcastle_issue-152-foo/`

## .gitignore

`preflight.sh` 要求 `.gitignore` 已包含 `/.worktrees/`；缺失时直接报错并提示用户手动添加 + commit，避免 preflight 偷改主仓。worktree 文件不污染主仓 git status。

## node_modules

`setup-worktree.sh` `cp -R node_modules <worktree>/`（best-effort）：
- ✅ 成功：省 30s+ npm install
- ❌ 失败 / 缺失：implementer 自己 `npm install`
- ⚠️ 跨平台原生模块（`better-sqlite3` / `sharp`）：跟主仓同机器通常不用 rebuild；出问题 implementer `npm rebuild`

## 共享 .git/

worktree 跟主仓共享 `.git/`：
- 主仓直接 `git branch -a` 能看到 worktree 上 branch
- Merger 在主仓 `git checkout main && git merge <branch>` 即可（无 push/fetch）
- 删 worktree 不删 branch；要删 branch 单独 `git branch -D <branch>`

## 清理时机

- **iteration 末尾**：成功 merge 的 branch → `cleanup-worktree.sh <branch>`
- **失败的 worktree**：同款 → `cleanup-worktree.sh <branch>` 直接 remove（fail-fast，下轮 `state.sh init` 后重新 setup 重派）
- **整轮结束**：`cleanup-all.sh [keep_list_file]` 批量清

## state.json

`.worktrees/.state.json` 维护本轮 fail issue 列表：

```json
{"failed_issues": [152, 140]}
```

`list-issues.sh` 自动排除这些 number。`state.sh reset-fails` 清空（开新一轮 dispatch 用）。
