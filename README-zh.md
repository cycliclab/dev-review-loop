<div align="center">

# 🔁 dev-review-loop

面向 AI Coding Agent 的 Schema 6 全局任务注册表 (`TODOs.md`) 与独立评审迭代循环 (`TODOs-<unit>`) 编排技能。

[![License: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/cycliclab/dev-review-loop/actions/workflows/ci.yml/badge.svg)](https://github.com/cycliclab/dev-review-loop/actions/workflows/ci.yml)
[![Skills](https://skills.sh/b/cycliclab/dev-review-loop)](https://www.skills.sh/cycliclab/dev-review-loop/dev-review-loop)
[![Python 3](https://img.shields.io/badge/python-3.9%2B-blue.svg)](skills/dev-review-loop/scripts/dev-review-loop)

**[English](README.md) · [简体中文](README-zh.md)**

</div>

`dev-review-loop` 管理全局任务注册表（`TODOs.md`）以及多个独立的自迭代单元（`TODOs-<unit>.md`）。项目级 `AGENTS.md` 定义 schema 6 阶段、部署模式、状态与完成规则；Skill 负责语义编排和迁移，CLI 负责确定性结构检查与状态操作。

## 核心亮点

- **主会话状态独占**：`TODOs.md` 与所有单元状态文件均由主会话管理，执行、审查、验证子代理仅返回限定作用域内的结果。
- **独立单元评审闭环**：支持多单元独立推进与自迭代，避免不同模块的状态互相污染。
- **确定性派发包与角色模板**：`--packet`/`--role`/`--format` 按角色裁剪数据包（`execution` 剥离重型套件，`verification` 含 Checklist 与失败计数，`review` 纯只读），配套无硬编码 `model` 的最小权限角色模板位于 `skills/dev-review-loop/assets/agents/`。
- **确定性 CLI**：通过 `skills/dev-review-loop/scripts/dev-review-loop` 执行初始化、列表、检查、状态、暂停、恢复、归档（含 `--partial`）、Handoff 契约（`--handoff-*`）与诊断（`--doctor`）；`--start`、`--run`、`--migrate` 仅用于会话编排。

## 环境要求

- Python 3.9+
- 支持 `SKILL.md` 的 Agent 运行时（Antigravity CLI、Codex、Claude Code、Gemini CLI）

## 安装方式

```bash
# 通过 skills CLI 安装
npx skills add cycliclab/dev-review-loop

# 或手动复制
cp -r skills/dev-review-loop ~/.agents/skills/

# 可选：安装配套最小权限角色 Agent 模板
mkdir -p ~/.agents/agents
cp skills/dev-review-loop/assets/agents/*.md ~/.agents/agents/
# Claude Code 用户可改为复制到 ~/.claude/agents/ 或 <project>/.claude/agents/。
```

## 使用方法

```text
$dev-review-loop --list-projects
$dev-review-loop --init /absolute/path/to/project
$dev-review-loop --start [path] [--unit <unit>]
$dev-review-loop --run [path] [--unit <unit>]
$dev-review-loop --check [path] [--unit <unit>]
$dev-review-loop --status [path] [--unit <unit>]
$dev-review-loop --packet [path] --unit <unit> --role <execution|verification|review> [--format markdown|json]
```

完整参数（含 `--archive`、`--partial`、`--packet`、`--handoff-*`、`--doctor`）、角色模板与 schema 6 不变量请参阅 `skills/usage.md`、`skills/cli.md`、`skills/README.md`、`skills/dev-review-loop/references/project-format.md`、`skills/dev-review-loop/references/agent-contracts.md` 与 `skills/dev-review-loop/assets/`（`--start`/`--run`/`--migrate` 为会话专用模式）。

## 仓库结构

```text
dev-review-loop/
├── README.md
├── README-zh.md
├── LICENSE
├── .gitignore
├── skills/
│   ├── README.md
│   ├── usage.md
│   ├── cli.md
│   └── dev-review-loop/
│       ├── SKILL.md
│       ├── agents/
│       │   └── openai.yaml
│       ├── assets/
│       │   ├── AGENTS-REVIEW-LOOP.md
│       │   └── agents/
│       │       ├── dev-worker.md
│       │       ├── dev-verifier.md
│       │       └── dev-reviewer.md
│       ├── references/
│       │   ├── agent-contracts.md
│       │   └── project-format.md
│       └── scripts/
│           ├── dev-review-loop
│           ├── dev-review-loop.cmd
│           ├── handoff_contract.py
│           └── tests/
└── evals/
    ├── trigger-eval-set.json
    ├── evals.json
    └── run_self_test.sh
```

## 质量验证

```bash
bash evals/run_self_test.sh
```

## 开源协议

[MIT](LICENSE)
