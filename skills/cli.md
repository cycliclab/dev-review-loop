# Dev Review Loop CLI

以下脚本路径相对于本目录 `skills/`（即 `skills/dev-review-loop/scripts/dev-review-loop`）。

## Commands

```bash
dev-review-loop/scripts/dev-review-loop --init /absolute/path/to/project
dev-review-loop/scripts/dev-review-loop --list-projects
dev-review-loop/scripts/dev-review-loop --check /absolute/path/to/project
dev-review-loop/scripts/dev-review-loop --check /absolute/path/to/project --unit <unit>
dev-review-loop/scripts/dev-review-loop --status /absolute/path/to/project
dev-review-loop/scripts/dev-review-loop --status /absolute/path/to/project --unit <unit>
dev-review-loop/scripts/dev-review-loop --pause /absolute/path/to/project
dev-review-loop/scripts/dev-review-loop --pause /absolute/path/to/project --unit <unit>
dev-review-loop/scripts/dev-review-loop --resume /absolute/path/to/project
dev-review-loop/scripts/dev-review-loop --resume /absolute/path/to/project --unit <unit>
dev-review-loop/scripts/dev-review-loop --archive /absolute/path/to/project --unit <unit>
dev-review-loop/scripts/dev-review-loop --archive /absolute/path/to/project --unit <unit> --partial
dev-review-loop/scripts/dev-review-loop --packet /absolute/path/to/project --unit <unit> --role <execution|verification|review> [--format markdown|json]
dev-review-loop/scripts/dev-review-loop --handoff-status /absolute/path/to/project
dev-review-loop/scripts/dev-review-loop --handoff-seal /absolute/path/to/project --unit <unit>
dev-review-loop/scripts/dev-review-loop --handoff-check /absolute/path/to/project --unit <unit>
dev-review-loop/scripts/dev-review-loop --handoff-export /absolute/path/to/project --unit <unit>
dev-review-loop/scripts/dev-review-loop --doctor [/absolute/path/to/project]
```

Windows PowerShell 使用 `dev-review-loop\scripts\dev-review-loop.cmd`。

除 `--list-projects` 和无路径的 `--doctor` 外，CLI 必须接收显式项目路径。`--unit` 在 `--archive`、`--packet`、`--handoff-seal`、`--handoff-check` 和 `--handoff-export` 中必填，在 `--check`、`--status`、`--pause` 和 `--resume` 中可选；`--partial` 仅适用于 `--archive`；`--role` 与 `--format` 仅适用于 `--packet`。

## Behavior

- `--init`：从模板 `dev-review-loop/assets/AGENTS-REVIEW-LOOP.md` 写入或刷新 schema 6 托管规则（空目录创建空注册表；已有 schema 6 项目保留现有单元并仅补缺 `## Human Decisions`），结构检查通过后登记项目。
- `--list-projects`：按绝对路径排序并读取当前 marker；缺失路径保留为 `schema=unavailable`。
- `--check`：只读检查项目；带 `--unit` 时只做局部诊断，不能替代项目级门禁。未决决策达到 4 条时返回 `DRL146` 并阻止后续流程。
- `--status`：只读输出单元元数据以及所有 TODO/Finding 和 Checklist 状态计数，包括零值。全局 `--status` 遇到 `DRL146` 时仍输出项目状态和未决决策数量，并返回非零退出码 `1`；带 `--unit` 的 `--status` 跳过决策板检查。
- `--pause`、`--resume`：省略 unit 时只列出合格单元；指定 unit 时执行一个状态转换并重新检查项目。
- `--archive`：只允许 complete 单元；完整模式要求项目级检查通过且文档齐全。`--partial` 在全局检查失败或单元文档缺失时移动现有输入、Checklist、轮次文档，并写入 `archive/<unit>/ARCHIVE.md` 记录已移动、缺失文档和归档时检查错误数；注册表条目保留。
- `--packet`：只读生成按角色裁剪的派发数据包（需配合 `--unit` 与 `--role`，支持 `--format markdown|json`）。`execution` 自动按轮次取当前任务或发现并剥离重型测试命令；`verification` 输出 Checklist 与失败次数；`review` 输出纯只读审查包；`json` 格式同时内嵌 `recommended_agent` 与 `report_schema`。
- `--handoff-status`：只读列出 handoff 状态和冲突。
- `--handoff-seal`：在项目外 authority store 封存 issued authority 或 verified receipt 摘要。
- `--handoff-check`：只读校验 handoff、authority anchor、摘要、回执和工作树约束。
- `--handoff-export`：只读导出通过校验的 handoff。
- `--doctor`：只读检查 Skill 包、命令文档、编译、测试、注册表、项目、框架边界和 handoff。

CLI 不支持 `--start`、`--run` 或 `--migrate`，不创建或执行单元，不运行实现测试，也不进行 schema 语义迁移。

## Exit Codes

- `0`：命令成功，或列表、状态和帮助正常输出。
- `1`：项目、状态、handoff 或 doctor 检查发现问题；4 条或更多未决人工决策会产生 `DRL146`，会话应停止当前 goal 后续派发和验证，并向用户列出待决项。
- `2`：参数、路径、编码或数据格式错误。

## State Directories

项目注册表优先读取 `${DEV_REVIEW_LOOP_STATE_DIR}/projects.json`，其次读取 `${CODEX_HOME}/state/dev-review-loop/projects.json`；两者均未设置时回退到 `skills/` 所在上级目录（`parents[3]`，如 `~/.agents` 或 `~/.codex`）下的 `state/dev-review-loop/projects.json`。handoff authority anchor 位于 `projects.json` 所在目录下的 `handoffs/<project-digest>/<handoff-id>.json`。

