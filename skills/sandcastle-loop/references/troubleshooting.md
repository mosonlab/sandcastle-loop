# Troubleshooting

## planner plan 校验失败（extract-plan.sh 非 0 退出）

主线把 planner final message 写入临时文件后跑 `extract-plan.sh`。失败原因（脚本 stderr 会说明具体哪条）：

- **`<plan>` tag 数 ≠ 1**：0 次 = planner 没输出；≥2 次 = 给了草稿 + 修订两版
- **JSON 非法**：`<plan>` 内不是合法 JSON
- **schema 不合规**：缺 `issues` / `number` 非正整数 / `title` 空 / `branch` 不匹配 `^sandcastle/issue-`

任一 → 主线重试 1 次（重调 planner）；仍失败 → ABORT。
检查 `~/.claude/agents/sandcastle-planner.md` 末尾"严格输出格式"节是否被改。

## planner 返回 `<plan>{"issues":[]}</plan>`

正常情况：
- 没有 open issue（全部 closed）
- 或全部 `do-not-agent` / 已被 fail 列表排除
- 或 backlog 仍有 open 但全部互相 blocked（罕见 · 用户介入 triage）

主线 break outer loop。

## subagent cwd 守卫失败

implementer / reviewer 第一步 `git branch --show-current` 输出 `main`：

- 严重 bug — subagent 不应该跑到这一步
- subagent 应自己 `gh issue comment` 报错 + 直接结束（不输出 COMPLETE）
- 主线收到无 COMPLETE → 当 fail
- 主线守卫会立刻发现并整轮 ABORT
- 如果实际改了主仓 main：`git status` 看 dirty → `git stash` 或 `git restore` 撤销

## toolchain 解析失败（detect-toolchain.sh / preflight 报错）

主线 Setup 跑 `detect-toolchain.sh` 解析 test / typecheck 命令：

- **识别不出生态**（无 package.json / pyproject.toml / Cargo.toml / go.mod）→ 在 `docs/sandcastle-loop.json` 或 `.sandcastle/loop.json` 声明 `{"test":"...","typecheck":"..."}`（typecheck 可省/留空）
- **自动识别错了**（如 monorepo、非标准命令）→ 同样用 `loop.json` 显式声明覆盖
- **preflight 报 "命令不在 PATH"** → 装对应工具（npm / pytest / cargo / go …）或改 `loop.json` 指向已装的命令
- typecheck 为空是**正常情况**（项目无类型检查工具）—— subagent 见空跳过 typecheck，不报错

## `git worktree add` 失败 — branch 已存在

`setup-worktree.sh` 已处理：先 `git worktree remove --force` + `git branch -D`。
仍失败 → `git worktree list` 看 stale 引用 → `git worktree prune`。

## 主仓 main 工作树脏（preflight 失败）

preflight.sh 检测主仓 dirty 直接 ABORT。可能原因：

- 用户有未 commit 改动 → 用户 commit 或 stash 后重跑
- `.gitignore` 缺 `/.worktrees/` 条目 → preflight 显式提示用户**手动**加 + commit（**不**偷改主仓 · B5 修复）
- `.worktrees/` 残留 → preflight grep -v 已排除，不会 dirty

## `npm install` 在 worktree 慢

主仓 `node_modules/` 存在 + `cp -R` 成功（看 worktree 里有 `node_modules/`）。
没生效 → 检查权限 / 磁盘空间。

## merger 冲突无法机器解

merger 自己 `git merge --abort` + 在 issue comment 说原因 + 继续下一个。
该 issue **保持 open**（label 不变）。

- 想下轮再选：什么都不做（下次 sandcastle-loop 会再 plan）
- 不想再选：人打 `do-not-agent` 标签（唯一硬门）

## merger 不关 issue（AC self-check 验证失败）

merger 在 `gh issue close` 前 verify implementer 留的 `## AC self-check` 评论：

- 找不到评论 → implementer 没遵守流程，不关 issue + 留 merger comment
- 评论里有 ❌ 未跟踪 → 不关 issue + 留 merger comment

人审 + 补 tracking issue 或人手关 issue。

## `gh issue list` 卡（代理）

本机 Clash Verge TUN 模式接管 git/curl/gh，**不需要** ALL_PROXY。如 gh 卡：

- 检查 TUN 是否开（`route get default` 看 utun）
- 临时 fallback：`ALL_PROXY=socks5://127.0.0.1:7897 gh issue list ...`

## subagent 跑超长（>30 min）

Claude Code 自身有 subagent 超时机制。超时 → tool_result 错误 → 主线当 fail：`state.sh add-fail` + `cleanup-worktree.sh <branch>`（统一 remove，下轮重派）。

## sandcastle-loop 跑了多 iteration 但都没新 commit

可能：
- 所有 open issue 的依赖都 blocked 在彼此身上 → planner 选了"最高优先候选" → implementer 跑不通（依赖确实没到位）
- 多数 open issue 没 `## Agent Brief` 评论 → implementer 自拒（fail-fast）→ planner 下轮再选无 brief 的循环
- 解：人审 issues + 重新 triage 依赖 / 拆 issue / 给未 triage 的 issue 跑 `/triage` 补 brief
