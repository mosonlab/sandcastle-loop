# 本轮任务

Review branch **`{{BRANCH}}`**（implementer 已完成 issue #{{TASK_ID}}: {{ISSUE_TITLE}}）。

- **WORKTREE_PATH**: `{{WORKTREE_PATH}}`

## 第一步：cwd 守卫

```bash
cd "{{WORKTREE_PATH}}"
pwd
git branch --show-current        # 必须 = {{BRANCH}}，⛔ 不能是 main
```

⛔ branch = main → 留 issue comment + 直接结束（不输出 COMPLETE）。

## 第二步：测试 / typecheck 命令（调用方已注入，不要自己探测）

- **test**：`{{TEST_CMD}}`
- **typecheck**：`{{TYPECHECK_CMD}}`（为空 → 本项目无 typecheck，跳过所有 typecheck 步骤；test 仍必跑）
- ⛔ 不准自己改用 integration / e2e / smoke 类命令

## 第三步：读约束 + 看 diff

```bash
# CODING STANDARDS：项目内 .sandcastle/CODING_STANDARDS.md 优先，否则 fallback user-level
cat .sandcastle/CODING_STANDARDS.md 2>/dev/null || cat ~/.claude/skills/sandcastle-loop/references/CODING_STANDARDS.md
gh issue view {{TASK_ID}}
git log -n 10 --oneline
git diff main..HEAD
```

## 第四步：项目硬约束

读 cwd 下 `CLAUDE.md` + `CONTEXT.md`。fallback：

{{PROJECT_RULES}}

## 第五步：执行（按 system prompt 流程）

6 方向扫改进 → 不改行为 → typecheck + test → `refactor(<scope>): post-implement cleanup` commit → `<promise>COMPLETE</promise>`

清白的代码不要硬找问题。"已经好了" → 直接 COMPLETE，**不**留 commit。
