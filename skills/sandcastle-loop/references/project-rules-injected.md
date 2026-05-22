# 项目硬约束 fallback（subagent 注入用）

⚠️ **本文件是通用 fallback**。如果 cwd 下有 `CLAUDE.md`，**优先读 CLAUDE.md 并以其为准**。本文件只补它没说的通用部分。

## 1. Commit 规范

Conventional Commits：

```
<type>(<scope>): <desc>
```

- `type`：`feat` / `fix` / `refactor` / `chore` / `test` / `docs` / `style`
- `scope`：从 issue / 改动文件路径推断
- title 英文，body 中英皆可

## 2. 测试反馈环（命令由调用方注入）

test / typecheck 命令由 sandcastle-loop 主线在 Setup 阶段统一解析（`detect-toolchain.sh`），再注入到 task prompt 的 **TEST_CMD** / **TYPECHECK_CMD**。**subagent 不自己探测**：

- 跑 test → 用注入的 TEST_CMD
- 跑 typecheck → 用注入的 TYPECHECK_CMD；**为空 → 本项目无 typecheck，跳过所有 typecheck 步骤**（test 仍必跑）
- ⛔ **不跑** integration / e2e / smoke 类命令（多数项目这类需 binary 下载 / 环境隔离，不入红绿循环）

测试失败 → 修，**不**绕过。RED 卡死 2 次修复仍未 GREEN → 留 issue comment + 退出（不 COMPLETE）。

## 3. 代码风格

- 沿用 repo 既有命名 / 错误处理 / 文件组织
- 不新引入框架 / 依赖 / 约定（除非 issue 明确要求）
- 不写无意义注释（命名能说明的不写注释）
- 不加假想需求的抽象

## 4. 安全 / 边界

- 外部输入（CLI 参数 / 用户消息 / 文件名 / URL）拼到文件路径 → 必须白名单正则 + `path.resolve(target).startsWith(path.resolve(baseDir))` 前缀验证
- 不写 `try { ... } catch { }` 静默吞错
- 不删 / 不重命名 public API（无 issue AC 明确要求）
- 不引入 `eval` / `new Function` / 类似动态执行

## 5. 单一职责

- 只做 issue + Agent Brief 范围内的事
- 顺手重构 / 加注释 / 改类型 = 越界
- 删"看似无用"的代码 = 越界（你看不到全局）
- 改无关测试 / 配置 = 越界

## 6. AC self-check（implementer 强制）

implementer 完工前**必须**在 issue 留 `## AC self-check` 评论：

- 每条 AC 标 ✅ / ⏭️ Deferred / ❌
- ⏭️ Deferred **必须**有 tracking issue 编号（如无则 `gh issue create` 开 follow-up）
- ❌ 未跟踪 = 不准 COMPLETE（视为 fail）

merger 关 issue 前 verify 此评论存在；找不到或有未跟踪 ❌ → 不关 issue。
