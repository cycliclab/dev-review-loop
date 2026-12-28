# Agent Contracts

Load this reference before dispatching the first unit agent, reviewer, or verifier in a run. It defines the handoff schema 3 contract, role packets, report templates, and CLI dispatch ladder.

## Handoff contract

The main session writes one `handoffs/<handoff-id>.json` record before implementation and seals it into the project-external authority store before dispatch. A handoff ID contains only ASCII letters, digits, `.`, `_`, and `-`, starts with a letter or digit, does not end in `.`, is at most 128 characters, and is not a Windows reserved device name. The orchestrator excludes the global authority store from every implementation-agent filesystem capability. JSON is the canonical YAML 1.2-compatible encoding. An implementation session reads the record without changing loop state and returns evidence under its `return` field.

```json
{
  "handoff_schema": 3,
  "handoff_id": "H-EXAMPLE-01",
  "framework": "dev-review-loop",
  "project_path": "/absolute/path/to/project",
  "implementation_path": "/absolute/path/to/project",
  "task_id": "unit-name",
  "delivery_id": "none",
  "stage_id": "round-1",
  "task_state": "active",
  "phase": "execution",
  "test_tier": "light",
  "deployment_mode": "source-first",
  "priority": "none",
  "input_revision": {"authoritative_inputs": "sha256:<digest>"},
  "implementation_scope": ["path:exact/scope"],
  "dependencies": [],
  "blockers": [],
  "required_checks": ["exact command"],
  "acceptance_criteria": ["binary decidable criterion"],
  "verification_checks": ["npm test"],
  "base_commit": "0123456789abcdef0123456789abcdef01234567",
  "handoff_state": "issued",
  "issued_by": "main-session",
  "issued_at": "2026-10-28T00:00:00Z",
  "issued_digest": "sha256:<canonical-issued-envelope-digest>",
  "state_history": [{"state": "issued", "actor": "main-session", "at": "2026-10-28T00:00:00Z"}]
}
```

`issued_digest` hashes the 23 `ISSUED_FIELDS` (`handoff_schema`, `handoff_id`, `framework`, `project_path`, `implementation_path`, `task_id`, `delivery_id`, `stage_id`, `task_state`, `phase`, `test_tier`, `deployment_mode`, `priority`, `input_revision`, `implementation_scope`, `dependencies`, `blockers`, `required_checks`, `acceptance_criteria`, `verification_checks`, `base_commit`, `issued_by`, `issued_at`) serialized with `json.dumps(..., sort_keys=True, separators=(",", ":"), ensure_ascii=False)`. Each `state_history` event requires a timezone-aware ISO-8601 `at`, strictly increasing timestamps, valid `actor` (`main-session` for `issued`/`verified`/`expired`, `implementation-session` for `accepted`/`working`/`returned`/`conflict`/`blocked`), and `issued_at == state_history[0].at`. Every `acceptance_criteria` item must be binary and decidable.

Canonical `return` object (required when `handoff_state` is `returned` or `verified`; `return.handoff_state` remains `"returned"` even after outer state becomes `"verified"`, `changed_files` must stay strictly inside `implementation_scope`, `checks` must match `required_checks` exactly, and `findings` must be `[]` for acceptance):

```json
{
  "handoff_id": "H-EXAMPLE-01",
  "handoff_state": "returned",
  "issued_digest": "sha256:<digest>",
  "implementation_commit": "abcdef0123456789abcdef0123456789abcdef01",
  "implementation_scope_digest": "sha256:<digest>",
  "changed_files": ["src/example.py"],
  "checks": [{"command": "exact command", "result": "passed", "exit_code": 0, "output_digest": "sha256:<digest>", "revision": "abcdef0123456789abcdef0123456789abcdef01"}],
  "findings": [],
  "summary": "Brief summary of changes."
}
```

Return acceptance requires a clean project worktree outside the exact handoff and verification-receipt paths. The handoff file cannot attest its own verification. The main session writes a separate receipt at `handoffs/verifications/<handoff-id>.json` outside the implementation scope (`verified_by` must be `"main-session"`, `verified_at` must equal `state_history[-1].at`, and `checks` must match `verification_checks` exactly), then seals the receipt digest into the project-external authority store:

```json
{
  "handoff_id": "H-EXAMPLE-01",
  "issued_digest": "sha256:<digest>",
  "project_path": "/absolute/path/to/project",
  "task_id": "unit-name",
  "verified_by": "main-session",
  "verified_at": "2026-10-28T01:00:00Z",
  "return_digest": "sha256:<canonical-return-digest>",
  "evidence_digest": "sha256:<digest>",
  "checks": [{"command": "npm test", "result": "passed", "exit_code": 0, "output_digest": "sha256:<digest>", "revision": "abcdef0123456789abcdef0123456789abcdef01"}]
}
```

Allowed transitions are `issued -> accepted -> working -> returned -> verified`, `issued -> expired`, `accepted -> conflict`, and `working -> blocked`. The main session alone creates `issued`, records `expired`, and records `verified`. Implementation sessions report `accepted`, `working`, `returned`, `conflict`, or `blocked`; those reports do not change unit state. Revision, scope, dependency, or acceptance drift causes the handoff to evaluate as `effective=expired` (sealed anchors are immutable; recover from `expired`, `conflict`, or `blocked` by issuing a new handoff with a new `handoff_id`). A task has at most one handoff in `issued`, `accepted`, or `working`. `conflict`, `expired`, and `blocked` handoffs cannot support completion.

## Execution packet

Assign one execution agent to the unit's current round. The agent executes every assigned item and may self-correct only with the assigned light checks before returning its terminal report. Medium/heavy suites are verification work and are never copied into `required_checks`.

Provide:

- unit identifier, round, and project/implementation workspace root;
- exact task identifiers;
- authoritative inputs and their precedence;
- current input and relevant acceptance criteria;
- implementation scope, allowed write paths, forbidden writes, and boundaries/non-goals;
- required checks;
- fixed `phase=execution` and `test_tier=light`;
- `deployment_mode=source-first` for incremental UI work, otherwise `not-applicable`;
- verification checks withheld from execution and reserved for the verification packet;
- known dependencies and blockers;
- evidence requirements, stop conditions, and required completion-report fields.

Require this report:

```text
Role: execution
Unit: <xxx>
Round: <n>
Tasks: <ids>
Result: completed | partial | blocked | failed
Changed paths: <paths>
Checks: <command or check -> result>
Evidence: <artifacts or observations>
Scope revision: <sha256 digest after the reported changes>
Decision source: <user instruction or project rule for ignored items, otherwise none>
Open items: <items>
Blockers: <items>
```

Execution checks may include syntax, type, lint, focused static analysis, source inspection, or a narrow contract that does not launch the application stack. They exclude `npm test`, Playwright, E2E, integration/Cypress suites, full regression, real-device acceptance, and equivalent medium/heavy suites. Incremental UI execution deploys source or uses a development server; `dist` is built and deployed only for canary or formal verification.

## Review packet

Provide the unit identifier, round, workspace root, authoritative inputs and precedence, unit scope, round input, authoritative acceptance criteria, boundaries/non-goals, forbidden writes (`[]` allowed writes), reported changes, evidence requirements, and stop conditions. Review is always pure read-only (`dev-reviewer`); repairs must be dispatched in the next round's `execution` phase via `dev-worker`.

Require this report (JSON mode matches the embedded `report_schema` with `findings: [...]` and `residual_gaps`):

```text
Role: review
Unit: <xxx>
Round: <n>
Result: clean | findings
Scope revision: <sha256 digest reviewed>
Finding: <stable id>
Expected: <required behavior>
Actual: <observed behavior>
Scope: <affected paths or behavior>
Evidence: <reproduction or source>
Acceptance criterion: <binary check>
Disposition: <decision source and reason for ignored findings, otherwise none>
Residual gaps: <unverified scope or none>
```

Return one complete finding record per defect. A clean result states the inspected scope, checks, and any residual gaps.

## Verification packet

Enter `verification` only after every assigned execution item has terminal evidence. Provide the unit identifier, round, workspace root, authoritative inputs and precedence, exact checklist entries (including cumulative failure counts and the 5-failure escalation threshold), implementation state to verify, boundaries/non-goals, forbidden writes (no repo or ledger edits), evidence requirements, and stop conditions. This packet owns `npm test`, Playwright, E2E, integration suites, full regression, built-`dist` canary deployment, and device acceptance. `dev-verifier` keeps zero repo/ledger edits (only ephemeral runtime test artifacts are permitted).

Require this report (JSON mode matches the embedded `report_schema`: top-level `scope_revision` plus a `results: [...]` array):

```text
Role: verification
Unit: <xxx>
Round: <n>
Scope revision: <sha256 digest verified>
Results: (one entry per Checklist check)
  Check: <checklist id>
  Result: pass | fail | blocked
  Target: implementation | input | external
  Revision: <sha256 digest for implementation/input, otherwise none>
  Evidence: <command, output, artifact, or observation>
  Coverage: <requirement scope covered>
  Gap: <unverified scope>
```

## Report handling

- Match every report to its dispatched role, unit, round, and task or check identifiers.
- Verify changed paths remain inside the assigned scope.
- Treat unsupported completion claims as open work.
- Treat partial coverage as incomplete verification.
- Accept `ignored` and `waived` only with an explicit user instruction or project-rule source.
- Accept `not_applicable` only with applicability evidence.
- Convert review findings into state only in the main session.
- Preserve raw evidence references when recording summarized state.

## CLI Dispatch Ladder

In local terminal CLI runtimes (`agy` / `codex` / `claude` / `gemini`), dispatch roles using this ladder:

1. **L1 (Default CLI path)**: Generate a deterministic, read-only packet first so heavy suites never leak into `execution` and live digests stay authoritative:
   - `dev-review-loop --packet <project> --unit <unit> --role execution [--format markdown|json]` -> dispatch `dev-worker` (`Read/Write/Edit/Bash`, light checks only)
   - `dev-review-loop --packet <project> --unit <unit> --role verification [--format markdown|json]` -> dispatch `dev-verifier` (`Read/Bash`, no `Write/Edit`)
   - `dev-review-loop --packet <project> --unit <unit> --role review [--format markdown|json]` -> dispatch `dev-reviewer` (`Read` only, zero shell/write)
   - Companion minimal-privilege role templates are bundled under `assets/agents/` (`dev-worker.md`, `dev-verifier.md`, `dev-reviewer.md`, with no hardcoded `model` field); copy them into `~/.agents/agents/` or `.claude/agents/` to pre-register, or read them directly as dispatch prompts when not pre-registered.
2. **L2 (`agy` in-session orchestration via `run_workflow`)**: Use `run_workflow` with `--packet --format json` and `schema=pkt["report_schema"]` to drive each stage separately under `with_budget`. `args["cli_path"]` must be resolved from this skill's own `scripts/dev-review-loop` path (never a bare PATH lookup). Reference snippet:

```python
import json, subprocess

def get_packet(cli_path, project, unit, role):
    out = subprocess.check_output(
        [cli_path, "--packet", project, "--unit", unit, "--role", role, "--format", "json"],
        text=True,
    )
    return json.loads(out)

async def run_execution(cli_path, project, unit):
    with with_budget(max_agents=2):
        phase("Execution")
        exec_pkt = get_packet(cli_path, project, unit, "execution")
        return await agent(json.dumps(exec_pkt, ensure_ascii=False), schema=exec_pkt["report_schema"], role=f"exec:{unit}", type_name="dev-worker")

async def run_verification(cli_path, project, unit):
    # Gate: main session has verified execution scope & marked round tasks terminal first.
    with with_budget(max_agents=2):
        phase("Verification")
        ver_pkt = get_packet(cli_path, project, unit, "verification")
        return await agent(json.dumps(ver_pkt, ensure_ascii=False), schema=ver_pkt["report_schema"], role=f"verify:{unit}", type_name="dev-verifier")

async def run_review(cli_path, project, unit):
    # Gate: main session has recorded verification Checklist results before generating rev_pkt.
    with with_budget(max_agents=2):
        phase("Review")
        rev_pkt = get_packet(cli_path, project, unit, "review")
        return await agent(json.dumps(rev_pkt, ensure_ascii=False), schema=rev_pkt["report_schema"], role=f"review:{unit}", type_name="dev-reviewer")
```

3. **L3 (Optional cross-process isolation)**: Use `--handoff-seal` / `--handoff-check` / `--handoff-export` only when dispatching an externally sandboxed process with restricted filesystem capabilities.
4. **No silent degradation**: If the host lacks subagents and isolated execution, stop and report the limitation instead of letting the main session self-execute, self-verify, and self-review.
