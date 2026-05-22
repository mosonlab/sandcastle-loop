# 失败恢复策略

设计原则：**fail fast，不留半成品**。失败的 worktree 统一 remove，下轮 `state.sh init` 后重新 setup 重派。如果某 issue 连续多轮失败，那是 issue 本身有问题 — 用户介入打 `do-not-agent` label。

## subagent 返回错误（rejected）

主线在单 message 内并发调用多个 Agent tool，单个 rejected 不阻断其他（Claude Code 等价 Promise.allSettled）。

处理：
1. log 失败 issue number + reason
2. `state.sh add-fail <N>` 标记本轮排除
3. `cleanup-worktree.sh <branch>` 直接 remove
4. 继续处理其他 subagent 的结果

## 完成判定 = 三条件

⚠️ **成功 = `commits > 0` AND `<promise>COMPLETE</promise>` AND `## AC self-check` 评论存在** 三者都满足。

| commit 数 | COMPLETE | AC self-check | 判定 | 处理 |
|---|---|---|---|---|
| 0 | 任何 | 任何 | fail（无产出）| `add-fail` + `cleanup-worktree` |
| ≥1 | 有 | 有 | ✅ 成功 | 进 reviewer / merger |
| ≥1 | **无** | 任何 | ❌ fail（半成品）| `add-fail` + `cleanup-worktree` |
| ≥1 | 有 | **无** | ❌ fail（漏流程）| `add-fail` + `cleanup-worktree` |

所有 fail 路径统一 remove worktree。`<promise>COMPLETE</promise>` 是 implementer 的"质量信号"——明确说"我跑完了 + AC self-check 评论已留"。`## AC self-check` 评论是 merger 关 issue 前的硬验证条件，主线提前校验早失败，避免浪费 reviewer + merger 一整轮。

## merger 失败

merger 中途解不了冲突 / 测试反复挂：

1. merger 应自己 `git merge --abort` 跳过该 branch（subagent system prompt 已规定）
2. 主线检测 merger 输出无 `<promise>COMPLETE</promise>` → 当部分完成
3. 整轮**不** abort；但 log 报警 + 失败的 branch 走标准 cleanup（remove）

## 主线守卫失败（主仓越界）

implementer / reviewer 返回后主线必跑：

```bash
git status --porcelain | grep -v -E "^\?\? \.worktrees/" || true   # 必须空
git rev-parse --abbrev-ref HEAD                                     # 必须 = main
```

任一异常：
- 列出 dirty 文件 / 当前 HEAD
- **整轮 ABORT** — 不进 reviewer / merger（防止半成品入 main）
- 报告给用户：建议 `git stash` 或 `git restore` 撤销越界改动 + 检查 subagent 哪里出错

## state.json 行为

`state.sh init`：每次新 sandcastle-loop run 自动跑（SKILL.md Setup 阶段强制），清空 fail 列表。

`state.sh add-fail <N>`：implementer 失败时主线调，往 `failed_issues` 追加。

**没有"持久化 fail 跨 run"** — 每次新 sandcastle-loop run 都从空 fail list 开始。

`state.sh reset-fails`：等价于 `init` 的别名，留作语义清晰。

## iteration > MAX 仍有 unblocked

主线达到 MAX_ITERATIONS（默认 10）但 plan 仍返回非空：

- 报告进度（已完成 vs 仍在 backlog）
- **明确标注退出原因**："撞 MAX_ITERATIONS 退出，剩 N 个 unblocked"（区分自然完工）
- 退出（不无限跑）
- 用户重跑 `/sandcastle-loop` 继续（新 run 会自动 reset fail list）

## 整轮中途用户 Ctrl+C

worktrees 残留在 `.worktrees/` 下，主仓 main 不脏（implementer 没 merge）：

- 想清理：`bash ~/.claude/skills/sandcastle-loop/scripts/cleanup-all.sh`
- 想恢复跑：直接 `/sandcastle-loop`（Setup 会清 state，但 worktree 残留要先 cleanup-all）

## state.json 损坏

`bash ~/.claude/skills/sandcastle-loop/scripts/state.sh init` 重置。
