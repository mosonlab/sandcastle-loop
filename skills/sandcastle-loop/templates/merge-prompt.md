# 本轮任务

把以下 branches merge 进 main + 关对应 issue（**先 verify AC self-check**）。

## Branches（按列表顺序 merge）

{{BRANCHES}}

## Issues（merge 完后 verify AC self-check 才关）

{{ISSUES}}

## 当前迭代号（关 issue 评论用）

{{ITER_LABEL}}

## 你的 cwd

项目根（**不**在 worktree 内）。当前 branch = `main`（调用方保证）。

## 第一步：测试 / typecheck 命令（调用方已注入，不要自己探测）

- **test**：`{{TEST_CMD}}`
- **typecheck**：`{{TYPECHECK_CMD}}`（为空 → 本项目无 typecheck，跳过所有 typecheck 步骤；test 仍必跑）
- ⛔ 不准自己改用 integration / e2e / smoke 类命令

## 第二步：项目硬约束

读 cwd 下 `CLAUDE.md`。fallback：

{{PROJECT_RULES}}

## 第二步 b：项目 override（sandcastle-loop 行为补丁，如本仓有的话）

{{PROJECT_OVERRIDES}}

## 第三步：执行（按 system prompt 流程）

1. 顺序对每个 branch：`git merge --no-ff <branch> -m "chore(merge): #<N> <issue_title>"`（**不**用 `--no-edit`，违反 Conventional Commits）
2. 冲突 → 智能解 → `git add` + `git commit -m "chore(merge): #<N> <issue_title>"`
3. 每次 merge 后跑 typecheck + test
4. 测试失败 → 修（commit `fix(merge): merge fix for #N`）→ 再下一 branch
5. 全部 merged → 对每个 issue **先 verify AC self-check 评论**：

```bash
gh issue view <N> --comments | grep -A 30 "## AC self-check"
```
   - ✅ 全 `[x]` ✅ 或 ⏭️ Deferred 都有 tracking → 关 issue（评论加 trace 信息）：
     ```bash
     MERGE_SHA=$(git log --grep="chore(merge): #<N>" -n 1 --pretty=%h)
     gh issue close <N> --comment "Merged via sandcastle-loop · {{ITER_LABEL}} · merge commit ${MERGE_SHA}"
     ```
   - ❌ 找不到评论 / 有 ❌ 未跟踪 → **不关** issue，留 comment：`sandcastle-merger: 未通过 AC verify，需人审`

6. 父 PRD 子 issue 全关 → 关 PRD
7. 输出 `<promise>COMPLETE</promise>`

## 失败兜底

某 branch 实在解不了 → `git merge --abort` + issue comment 说原因 + 跳过继续下一个。**不**关该 issue。
