#!/usr/bin/env bash
# dev-review-loop self-test harness
set -u
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL_DIR="$REPO_DIR/skills/dev-review-loop"
PASS=0
FAIL=0

ok()   { PASS=$((PASS+1)); echo "  PASS  $1"; }
bad()  { FAIL=$((FAIL+1)); echo "  FAIL  $1"; }

find_validator() {
  if [ -n "${QUICK_VALIDATE:-}" ] && [ -f "$QUICK_VALIDATE" ]; then
    echo "$QUICK_VALIDATE"; return 0
  fi
  for candidate in \
    "$HOME/.agents/skills/skill-creator/scripts/quick_validate.py" \
    "$HOME/.gemini/config/skills/skill-creator/scripts/quick_validate.py" \
    "$HOME/.claude/skills/skill-creator/scripts/quick_validate.py" \
    "$HOME"/.config/gemini-multi/profiles/*/.gemini/config/skills/skill-creator/scripts/quick_validate.py; do
    if [ -f "$candidate" ]; then
      echo "$candidate"; return 0
    fi
  done
  return 1
}

echo "=============================================================="
echo " dev-review-loop self-test"
echo "=============================================================="

echo "[1/6] skill-creator quick_validate.py"
if VALIDATOR="$(find_validator)"; then
  if OUT="$(python3 "$VALIDATOR" "$SKILL_DIR" 2>&1)"; then
    ok "quick_validate.py passed: $OUT"
  else
    bad "quick_validate.py failed: $OUT"
  fi
elif [ "${STRICT_VALIDATE:-0}" = "1" ]; then
  bad "quick_validate.py not found (STRICT_VALIDATE=1)"
else
  echo "  SKIP  quick_validate.py not found"
fi

echo "[2/6] Required files and bundle hygiene check"
MISSING=0
for f in \
  "$REPO_DIR/README.md" \
  "$REPO_DIR/README-zh.md" \
  "$REPO_DIR/LICENSE" \
  "$REPO_DIR/skills/README.md" \
  "$REPO_DIR/skills/usage.md" \
  "$REPO_DIR/skills/cli.md" \
  "$SKILL_DIR/SKILL.md" \
  "$SKILL_DIR/agents/openai.yaml" \
  "$SKILL_DIR/assets/AGENTS-REVIEW-LOOP.md" \
  "$SKILL_DIR/assets/agents/dev-worker.md" \
  "$SKILL_DIR/assets/agents/dev-verifier.md" \
  "$SKILL_DIR/assets/agents/dev-reviewer.md" \
  "$SKILL_DIR/references/project-format.md" \
  "$SKILL_DIR/references/agent-contracts.md" \
  "$SKILL_DIR/scripts/dev-review-loop" \
  "$SKILL_DIR/scripts/handoff_contract.py" \
  "$REPO_DIR/evals/trigger-eval-set.json" \
  "$REPO_DIR/evals/evals.json"; do
  if [ ! -s "$f" ]; then
    echo "    missing or empty: $f"
    MISSING=$((MISSING+1))
  fi
done
STRAY=0
for forbidden in README.md usage.md cli.md docs; do
  if [ -e "$SKILL_DIR/$forbidden" ]; then
    echo "    forbidden inside skill bundle: $SKILL_DIR/$forbidden"
    STRAY=$((STRAY+1))
  fi
done
if [ "$MISSING" -eq 0 ] && [ "$STRAY" -eq 0 ]; then
  if grep -qE '^model:' "$SKILL_DIR"/assets/agents/*.md; then
    bad "bundled agent templates must not contain hardcoded model field"
  else
    ok "all 18 required files present, bundle clean, no hardcoded model field"
  fi
else
  bad "missing=$MISSING stray=$STRAY"
fi

echo "[3/6] Eval JSON schema check"
if python3 - "$REPO_DIR/evals/trigger-eval-set.json" "$REPO_DIR/evals/evals.json" <<'PY' >/dev/null 2>&1
import json, sys
trigger = json.load(open(sys.argv[1], encoding="utf-8"))
assert isinstance(trigger, list) and len(trigger) == 20
pos = sum(1 for item in trigger if item.get("should_trigger") is True)
neg = sum(1 for item in trigger if item.get("should_trigger") is False)
assert pos == 10 and neg == 10, (pos, neg)
evals = json.load(open(sys.argv[2], encoding="utf-8"))
assert evals.get("skill_name") == "dev-review-loop"
assert isinstance(evals.get("evals"), list) and len(evals["evals"]) >= 1
PY
then
  ok "trigger-eval-set.json (10/10) and evals.json valid"
else
  bad "eval JSON validation failed"
fi

echo "[4/6] CLI --help smoke check"
if python3 "$SKILL_DIR/scripts/dev-review-loop" --help >/dev/null 2>&1; then
  ok "CLI --help exited 0"
else
  bad "CLI --help failed"
fi

echo "[5/6] Unit tests"
if python3 -m unittest discover -s "$SKILL_DIR/scripts/tests" -v >/dev/null 2>&1; then
  ok "unittest suite passed"
else
  bad "unittest suite failed"
fi

echo "[6/6] Isolated CLI --doctor check"
TMP_STATE="$(mktemp -d)"
if DEV_REVIEW_LOOP_STATE_DIR="$TMP_STATE" python3 "$SKILL_DIR/scripts/dev-review-loop" --doctor >/dev/null 2>&1; then
  ok "CLI --doctor passed in isolated state dir"
else
  bad "CLI --doctor failed"
fi
rm -rf "$TMP_STATE"

echo "--------------------------------------------------------------"
echo "Summary: PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
