---
name: dev-review-loop
description: Initialize, list, start, run, migrate, check, inspect, pause, resume, archive, orchestrate, or diagnose schema 6 projects governed by a global TODOs.md registry, cumulative CHECKLIST-*.md files, and independent multi-round TODOs-*.md review loops. Use this skill whenever the user wants multi-round execution, verification, and adversarial review separation, migrates schema 1-5 review loops to schema 6, manages human decision gates (DRL146), pauses/resumes/archives units (including partial archive), seals/checks/exports handoffs with external verification receipts, or runs review-loop status, check, or doctor diagnostics. Do not use for single-pass quick-test smoke runs (dev-quick-test), dual-workspace MVP specs (dev-mvp-spec), one-off PR or commit code reviews, standalone document reviews, or ad-hoc single-bug fixes.
license: MIT
metadata:
  author: cycliclab
  category: workflow-orchestration
  tags: [ReviewLoop, TODO, Schema6, Orchestration]
---

# Dev Review Loop

Apply the nearest project `AGENTS.md` as the authority for state names, document semantics, transitions, and acceptance. This skill supplies the protocol; it does not replace project rules or become a second state store.

## Authority

- Keep `TODOs.md` and every unit state document under main-session ownership so parallel subagents cannot overwrite shared state.
- Treat persisted project files and verified worktree evidence as authoritative.
- Let agents change only their assigned `path:` implementation scopes.
- Convert agent reports into state transitions only after independent verification.
- Accept `ignored` and `waived` only from an explicit user instruction or project rule.
- Keep each unit's scope, round sequence, checklist, findings, revisions, and evidence isolated.

Read [agent contracts](references/agent-contracts.md) before the first dispatch in a run. Read [project format](references/project-format.md) before initialization, migration, or repair.

## Modes

- With no mode flag, do not inspect or modify a project. Summarize agent-session modes (`--list-projects`, `--init`, `--start`, `--run`, `--migrate`, `--check`, `--status`, `--pause`, `--resume`, `--archive`, `--packet`, `--handoff-status`, `--handoff-seal`, `--handoff-check`, `--handoff-export`, `--doctor`, `--unit`, `--input`, `--partial`, `--role`, `--format`) and CLI modes, explaining path resolution, unit selection, migration, and that `--start`/`--run`/`--migrate` are session-only.
- `--list-projects` runs the CLI without resolving a project from the current directory. Report every registered absolute path and its currently detected schema; preserve unavailable entries as `schema=unavailable`.
- `--init <project-path>` initializes an empty project or refreshes a schema 6 managed rules block from [assets/AGENTS-REVIEW-LOOP.md](assets/AGENTS-REVIEW-LOOP.md), then registers the normalized project path and schema in the global project registry. Older schemas, unmanaged review-loop files, and projects managed by `dev-mvp-spec` or `dev-quick-test` (`DRL900`) are refused.
- `--start [project-path] [--unit <unit>] [--input <file>]` (session-only) resolves the project, reads the request or input, requires a concrete task, runs the semantic intake gate below, initializes if needed, derives the identifier only when omitted, creates exactly one registered unit with round 1 tasks and Checklist, calculates its input revision, activates it when gates pass, runs the global check, and executes round 1. A bare `--init` never invents a unit.
- `--run [project-path] [--unit <unit>]` (session-only) lists eligible `active` units when omitted, then reconciles and continues the selected active unit without changing a paused unit.
- `--migrate <project-path>` (session-only) preserves current working-tree bytes, backs up every replaced loop document under `.dev-review-loop/migrations/schema<old>/` with an `.old.md` name, translates task meaning and evidence into schema 6, initializes verification failure counts to zero, preserves decision history, replaces the managed rules block from [assets/AGENTS-REVIEW-LOOP.md](assets/AGENTS-REVIEW-LOOP.md), runs the global check, and finishes by running CLI `--init` so the migrated project enters the registry. Abort on backup conflicts or ambiguous status mappings.
- `--check [project-path] [--unit <unit>]` uses the explicit path or nearest managed project root without editing the project. Treat the unfiltered check as the only structural completion gate because `--unit` omits cross-unit conflicts and global decision gates.
- `--status [project-path] [--unit <unit>]` reports unit metadata and counts for every Task/Finding and Checklist status, including zero counts, without editing state.
- Treat `DRL146` from `--check` as a hard goal gate: stop further dispatch and verification, report the pending decision rows, and request human decisions. `--status` may return exit code `1` for this gate while still printing project state and pending decision count.
- `--pause [project-path] [--unit <unit>]` and `--resume [project-path] [--unit <unit>]` list eligible `active` or `paused` units when `--unit` is omitted. Persist the state change via the CLI; resume reconciles revisions, dependencies, blockers, and worktree before continuing only that unit.
- `--archive <project-path> --unit <unit> [--partial]` archives only `complete` units into `archive/<unit>/`. Standard mode requires a passing global check and all unit documents present; `--partial` moves available files even when checks fail or documents are missing, writing `archive/<unit>/ARCHIVE.md` with moved files, missing files, and check issue count (rolling back on write errors) while retaining the registry entry.
- `--packet [project-path] --unit <unit> --role <execution|verification|review> [--format markdown|json]` generates a read-only, role-trimmed dispatch packet (`execution` selects the active round input and strips any accidental heavy check commands; `verification` includes the cumulative Checklist and failure counts; `review` is pure read-only; `--format json` includes `recommended_agent` and `report_schema`; direct CLI requires an explicit `<project-path>`). Pair with minimal-privilege CLI agents `dev-worker`, `dev-verifier`, and `dev-reviewer` (templates bundled under [assets/agents/](assets/agents/)); stop explicitly rather than self-grading if the host lacks subagents.
- `--handoff-seal [project-path] --unit <unit>` requires a cross-platform safe handoff identifier and a clean Git worktree outside handoff files. Seal `issued` before dispatch and seal `verified` after writing the external receipt. Store authority anchors outside the project so implementation agents cannot rewrite their own anchor. Dispatch implementation agents with a filesystem capability limited to the declared implementation scope and handoff return file; a same-user unrestricted process is outside this authority model.
- `--handoff-status [project-path]`, `--handoff-check [project-path] --unit <unit>`, and `--handoff-export [project-path] --unit <unit>` read handoff schema 3 records from `handoffs/*.json` without dispatching agents or changing loop state. Reject records without a matching out-of-project authority anchor.
- A `verified` handoff requires a separate main-session receipt at `handoffs/verifications/<handoff-id>.json` and a sealed receipt digest; never accept verification embedded in the handoff file because self-attestation defeats independent review. Keep the receipt outside every implementation scope.
- `--doctor [project-path]` reports package, documentation, compilation, tests, registry, framework-boundary, and handoff defects without repairing them.

Resolve the CLI from this skill's own `scripts/dev-review-loop` path (Windows: `scripts\dev-review-loop.cmd`). Never pass `--start`, `--run`, or `--migrate` to the CLI. Except `--list-projects` and pathless `--doctor`, CLI modes require an explicit project path. Exit codes: `0` ok, `1` check/status/handoff/doctor failure (including `DRL146`), `2` invalid arguments/path/encoding/format. State directory lookup: `${DEV_REVIEW_LOOP_STATE_DIR}/projects.json`, then `${CODEX_HOME}/state/dev-review-loop/projects.json`, then `<skills-parent>/state/dev-review-loop/projects.json`.

- In verification, count at most one failed result per Checklist entry per verification batch. At failure 5, mark the entry `blocked` and add a `pending` human decision row to `TODOs.md`; finish the current batch, then set the unit `blocked` with blocker type `decision`. More than three pending decisions triggers `DRL146` so repeated failing loops stop for human judgment instead of spinning indefinitely.
- When the user resolves a decision, change its board row to `resolved` and replace its evidence with `source=<source>; decision=<decision>; evidence=<evidence>`. Apply that decision to the criterion, set the Checklist entry to `pending` for re-verification or to a justified terminal status, and clear the unit's decision blocker when no pending decisions remain for that unit. Keep resolved rows as history; any later failed batch that raises `Failures` above the last resolved decision's count must create a new `pending` decision row (`DRL218`).

## Initialize

1. Read the project rules and inspect existing task material.
2. Derive one stable identifier for each independently executable unit.
3. Record schema 6 registry fields, phase, explicit deployment mode, JSON arrays, current input revision, and parseable implementation scopes.
4. Create the initial task table and cumulative checklist for each unit.
5. Set a unit to `active` only when dependencies, revisions, tasks, checks, and blocker fields satisfy the project rules.
6. Run the global structural check. Keep every reported error open before dispatch.
7. Register the project globally only after the structural check passes.

## Resume

1. Reconcile every registry entry with its unit documents and current input and scope digests.
2. Reset stale clean reviews and implementation evidence before further state transitions.
3. Keep conflicting, missing, or unverifiable state open and record the blocker type and resume condition.
4. Select active units whose dependencies are satisfied.
5. Run units concurrently only when their declared `path:` scopes do not overlap.
6. Run the global structural check before dispatch.

## Semantic intake gate

Before creating a unit from either a request or `--input`, identify its observable outcome, implementation scope, excluded work, constraints, dependencies, environment, normal and failure acceptance, and evidence owner. Preserve the original requirement and its source. Normalize wording only when meaning is unchanged. Ask the user only about missing decisions that materially affect implementation or acceptance; do not invent answers. For routine unambiguous tasks, complete this pass without an interview. Use a separate interactive grilling skill only when explicitly requested or when the user accepts a deeper interview.

Write execution actions into the Task table and independently decidable acceptance into the Checklist. An item whose wording says to validate an external behavior remains open until that validation occurs; preparation for an external check is a distinct execution task. Give each criterion an observable expected result, exact check or observation, evidence target, and normal/failure coverage as applicable. Do not use a generic instruction to re-read the TODO as the check. Put new product requirements into authoritative input before execution; start a separate unit when they can be accepted independently. Review findings record observed mismatches against already accepted requirements.

## Run a unit round

1. Round 1 uses `TODOs-xxx.md`; round `r > 1` uses `TODOs-xxx-round[r-1].md`.
2. Build a minimal packet from authoritative inputs, current open items, relevant checklist entries, scope, dependencies, blockers, required checks, and evidence requirements.
3. Set the unit phase to `execution` and dispatch one execution agent covering all open items in the current round. Give it only light checks; keep `npm test`, Playwright, E2E, integration suites, full regression, and device acceptance out of the execution packet so medium/heavy suites remain reserved for independent verification.
4. Verify reported paths, checks, evidence, and current worktree state. Record only verified results.
5. After every execution item is terminal, set the unit phase to `verification`. Dispatch verification agents to run every Checklist check, including medium/heavy suites. For incremental UI, use source-first deployment during execution and built `dist` only for canary or verification.
6. Dispatch an independent adversarial review against the verified round.
7. Normalize each valid finding into the schema 6 round table and add its linked checklist criterion. Set phase to `iteration` while creating the next round, then return it to `execution`.
8. Advance to the next round when findings remain. Reset final review and final revision.
9. On a clean review, calculate the current implementation digest and apply the completion gate while phase remains `verification`.

## Completion gate

Mark a unit `complete` only when every task and finding is `resolved` or explicitly `ignored`, every checklist entry is terminal, the final review is clean at the current scope digest, dependencies are satisfied, and no blocker remains. Record final evidence in `TODOs.md`, then run the global structural check.

## State-writing discipline

The main session originates and approves every transition. A helper may mechanically persist an authorized update, but it never chooses a state. Agents return reports; they do not edit loop-state documents.
