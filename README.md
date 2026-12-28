<div align="center">

# 🔁 dev-review-loop

Schema 6 project orchestrator governed by a global `TODOs.md` registry and independent `TODOs-<unit>` review loops.

[![License: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/cycliclab/dev-review-loop/actions/workflows/ci.yml/badge.svg)](https://github.com/cycliclab/dev-review-loop/actions/workflows/ci.yml)
[![Skills](https://skills.sh/b/cycliclab/dev-review-loop)](https://www.skills.sh/cycliclab/dev-review-loop/dev-review-loop)
[![Python 3](https://img.shields.io/badge/python-3.9%2B-blue.svg)](skills/dev-review-loop/scripts/dev-review-loop)

**[English](README.md) · [简体中文](README-zh.md)**

</div>

`dev-review-loop` manages a global task registry (`TODOs.md`) alongside independent self-iterating unit loops (`TODOs-<unit>.md`). Project-level `AGENTS.md` defines schema 6 phases, deployment modes, states, and completion criteria; the skill handles semantic orchestration and migration while the CLI executes deterministic structural checks and state transitions.

## Highlights

- **Main-session state ownership**: Only the main session writes `TODOs.md` and unit state files; execution, review, and verification subagents return scoped results.
- **Independent review loops**: Run multiple units in parallel or sequentially without cross-contaminating review states.
- **Role-trimmed dispatch packets & templates**: `--packet`/`--role`/`--format` builds deterministic packets (`execution` strips heavy suites, `verification` carries Checklist + failure counts, `review` is pure read-only), paired with model-agnostic role templates under `skills/dev-review-loop/assets/agents/`.
- **Deterministic CLI**: Initialize, list, check, inspect, pause, resume, archive (`--partial`), manage handoffs (`--handoff-*`), and diagnose (`--doctor`) schema 6 projects via `skills/dev-review-loop/scripts/dev-review-loop` (`--start`, `--run`, and `--migrate` are session-only modes).

## Requirements

- Python 3.9+
- An agent runtime supporting `SKILL.md` directories (Antigravity CLI, Codex, Claude Code, Gemini CLI)

## Installation

```bash
# Via skills CLI
npx skills add cycliclab/dev-review-loop

# Or copy manually
cp -r skills/dev-review-loop ~/.agents/skills/

# Optional: install companion minimal-privilege role agent templates
mkdir -p ~/.agents/agents
cp skills/dev-review-loop/assets/agents/*.md ~/.agents/agents/
# For Claude Code, copy to ~/.claude/agents/ or <project>/.claude/agents/ instead.
```

## Usage

```text
$dev-review-loop --list-projects
$dev-review-loop --init /absolute/path/to/project
$dev-review-loop --start [path] [--unit <unit>]
$dev-review-loop --run [path] [--unit <unit>]
$dev-review-loop --check [path] [--unit <unit>]
$dev-review-loop --status [path] [--unit <unit>]
$dev-review-loop --packet [path] --unit <unit> --role <execution|verification|review> [--format markdown|json]
```

See `skills/usage.md`, `skills/cli.md`, `skills/README.md`, `skills/dev-review-loop/references/project-format.md`, `skills/dev-review-loop/references/agent-contracts.md`, and `skills/dev-review-loop/assets/` for complete options (including `--archive`, `--partial`, `--packet`, `--handoff-*`, `--doctor`), bundled role templates, and schema 6 invariants (`--start`/`--run`/`--migrate` are session-only).

## Repository Structure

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

## Quality Evidence

```bash
bash evals/run_self_test.sh
```

## License

[MIT](LICENSE)
