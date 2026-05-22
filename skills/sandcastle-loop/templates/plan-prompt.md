# 本轮任务

当前所有 open issues（已排除本轮 fail + `do-not-agent` label · body 截 500 字符 · Agent Brief 可能为 null）：

<issues-json>
{{ISSUES_JSON}}
</issues-json>

按你的 system prompt 流程出 `<plan>JSON</plan>`：

1. **优先**用每个 issue 的 `agent_brief` 字段判依赖（Key interfaces 交集 = blocked）
2. 无 `agent_brief` 的 fallback `body` + `title` 文本推断 3 条 blocked-by 标准
3. **MAX_PARALLEL = {{MAX_PARALLEL}}** — 单轮最多列 {{MAX_PARALLEL}} 个 unblocked issue（按优先级 / 依赖弱度排）
4. ⚠️ 响应中**只能出现一个 `<plan>` 起始 tag** — 主线会校验，不为 1 次将 abort + retry

## 项目 override（sandcastle-loop 行为补丁，如本仓有的话）

{{PROJECT_OVERRIDES}}

输出 `<plan>...</plan>` 后**立即 stop**。
