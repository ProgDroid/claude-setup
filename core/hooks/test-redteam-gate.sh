#!/usr/bin/env bash
# Tests for redteam-gate.sh.
#
# Run:  bash core/hooks/test-redteam-gate.sh
#
# The gate shipped 2026-08-26 with no test at all, and wrong review lenses stayed wired in
# for ten days without anything noticing.
#
# Every absence assertion below has a presence sibling in the same case, so an empty
# or crashed hook fails loudly instead of passing every "must not mention" check.

set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
HOOK="$DIR/redteam-gate.sh"
pass=0; fail=0
ok()  { echo "  PASS: $1"; pass=$((pass + 1)); }
bad() { echo "  FAIL: $1"; fail=$((fail + 1)); }

command -v jq >/dev/null 2>&1 || { echo "jq required"; exit 2; }

raw() { printf '{"tool_input":{"file_path":"%s"}}' "$1" | HOME="$2" bash "$HOOK"; }
ctx() { raw "$1" "$2" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null; }

has()    { case "$2" in *"$1"*) return 0 ;; *) return 1 ;; esac; }

NO="$(mktemp -d)"

SPEC="/repo/docs/superpowers/specs/2026-09-06-thing-design.md"
PLAN="/repo/docs/superpowers/plans/2026-09-06-thing.md"
OTHER="/repo/docs/notes/2026-09-06-thing.md"
WINPLAN='G:\\repo\\docs\\superpowers\\plans\\2026-09-06-thing.md'

echo "== paths that must not trigger =="

out="$(raw "$OTHER" "$NO")"
[ -z "$out" ] && ok "an unrelated .md produces no output" \
              || bad "unrelated .md produced: $out"

out="$(raw "" "$NO")"
[ -z "$out" ] && ok "an empty file_path produces no output" \
              || bad "empty file_path produced: $out"

echo "== spec gate =="

s_no="$(ctx "$SPEC" "$NO")"

has "RED-TEAM GATE (spec)" "$s_no" \
  && ok "spec path fires the spec gate" \
  || bad "spec path did not fire"

has "80 percent of the value" "$s_no" \
  && ok "spec asks for the simpler-design alternative" \
  || bad "spec lost the simpler-design question"

has "assumed rather than established" "$s_no" \
  && ok "spec asks which requirement is assumed" \
  || bad "spec lost the assumed-requirement question"

has "collide with in 6 months" "$s_no" \
  && ok "spec asks about the 6-month constraint" \
  || bad "spec lost the 6-month question"

echo "== plan gate =="

p_no="$(ctx "$PLAN" "$NO")"

has "RED-TEAM GATE (plan)" "$p_no" \
  && ok "plan path fires the plan gate" \
  || bad "plan path did not fire"

has "what breaks in 6 months" "$p_no" \
  && ok "plan asks what breaks in 6 months" \
  || bad "plan lost its inline objections"

# Added 2026-12-18: reading passed false premises that only running something disproved.
has "RUN the command, test or query" "$p_no" \
  && ok "plan gate makes the reviewer run the premises" \
  || bad "plan gate lets the reviewer pass a premise by reading"

has "could not be run" "$p_no" \
  && ok "plan gate asks which premises were not run" \
  || bad "plan gate does not ask which premises were not run"

echo "== reporting contract =="

# The subagent used to be given no size budget at all, so it wrote an essay, the
# transport clipped it, and recovering the tail cost a second round trip. The full
# review now goes to a file and only three lines come back.
for label in spec plan; do
  case "$label" in
    spec) body="$s_no" ;;
    plan) body="$p_no" ;;
  esac

  has "docs/superpowers/reviews/" "$body" \
    && ok "$label names the reviews directory for the full write-up" \
    || bad "$label does not tell the subagent where to write the review"

  has "RETURN only" "$body" \
    && ok "$label bounds what comes back" \
    || bad "$label does not bound the returned report"

  has "redteam.md" "$body" \
    && ok "$label names the review filename suffix" \
    || bad "$label does not name the review file suffix"

  # The review file's name is keyed to the artifact kind (2026-10-30):
  # with only "same date and topic" to go on, a spec review was filed as
  # <date>-<topic>-redteam.md and then passed for the plan's review.
  case "$label" in
    spec) want="2026-09-06-thing-design-redteam.md" ;;
    plan) want="2026-09-06-thing-plan-redteam.md" ;;
  esac
  has "as $want" "$body" \
    && ok "$label names its exact, kind-keyed review file" \
    || bad "$label does not name the exact review file $want"

  # Added 2026-10-05 (probe-failures section 20): the implicature check rides on
  # BOTH gates.
  has "FIXED CHECK" "$body" && has "decomposed until its parts sum" "$body" \
    && ok "$label carries the joint-implicature fixed check" \
    || bad "$label is missing the joint-implicature fixed check"
done

# Safety: the review file must not itself trip the gate, or writing a review starts
# another review, which writes a review...
#
# The directory is READ OUT OF THE MESSAGE rather than hardcoded here. Hardcoding
# reviews/ would keep passing if someone repointed the instruction at plans/ -- the
# gate would loop and the test would not notice, because it would still be probing
# the safe path. This asserts the predicate the subagent will actually act on.
review_dir="$(printf '%s' "$p_no" | sed -E 's/.*WRITE its complete review to ([^ ]+).*/\1/')"
[ -n "$review_dir" ] && [ "$review_dir" != "$p_no" ] \
  && ok "the review directory can be read out of the message ($review_dir)" \
  || bad "could not extract the review directory from the message"

out="$(raw "/repo/${review_dir}2026-09-06-thing-redteam.md" "$NO")"
[ -z "$out" ] \
  && ok "writing a review to the instructed path does not re-trigger the gate" \
  || bad "the instructed review path re-triggers the gate - infinite loop"

echo "== rewrite of an already red-teamed artifact =="

# Added 2026-10-28: the gate fired again when a spec was rewritten to fold in its
# own red team's findings, and the user chose to skip the second pass. With a review already
# on disk the gate now hands that choice to the user instead of demanding another subagent.
R="$(mktemp -d)"; mkdir -p "$R/docs/superpowers/specs" "$R/docs/superpowers/plans" "$R/docs/superpowers/reviews"
RSPEC="$R/docs/superpowers/specs/2026-10-28-thing-design.md"
RPLAN="$R/docs/superpowers/plans/2026-10-28-thing.md"

first="$(ctx "$RSPEC" "$NO")"
has "RED-TEAM GATE (spec)" "$first" && ! has "already has a red-team review" "$first" \
  && ok "a spec with no review on disk gets the full gate" \
  || bad "a spec with no review was treated as a rewrite"

: > "$R/docs/superpowers/reviews/2026-10-28-thing-design-redteam.md"
again="$(ctx "$RSPEC" "$NO")"
has "already has a red-team review" "$again" && has "2026-10-28-thing-design-redteam.md" "$again" \
  && ok "a spec rewritten after its review names that review" \
  || bad "a spec rewrite did not notice its existing review"
has "ask the user" "$again" && has "RED-TEAM GATE (spec)" "$again" \
  && ok "the rewrite gate asks the user and keeps the full gate for a substantive rewrite" \
  || bad "the rewrite gate lost the ask or the full-gate fallback"
has "redteam-2.md" "$again" \
  && ok "a second review is told not to overwrite the first" \
  || bad "a second review would overwrite the first"

# The SPEC's review must not count as the PLAN's: same date and topic, different file.
p_first="$(ctx "$RPLAN" "$NO")"
has "RED-TEAM GATE (plan)" "$p_first" && ! has "already has a red-team review" "$p_first" \
  && ok "the spec's review does not count as a review of the plan" \
  || bad "the plan was treated as reviewed because its spec was"

# The case that bit (2026-10-30): a spec review filed WITHOUT -design.
# A kindless name cannot be told apart from a plan review, so it never counts for the plan.
: > "$R/docs/superpowers/reviews/2026-10-28-thing-redteam.md"
p_kindless="$(ctx "$RPLAN" "$NO")"
has "RED-TEAM GATE (plan)" "$p_kindless" && ! has "already has a red-team review" "$p_kindless" \
  && ok "a kindless -redteam.md (a spec review missing -design) does not count for the plan" \
  || bad "a kindless review suppressed the plan gate's first run"

: > "$R/docs/superpowers/reviews/2026-10-28-thing-plan-redteam.md"
p_again="$(ctx "$RPLAN" "$NO")"
has "already has a red-team review" "$p_again" && has "2026-10-28-thing-plan-redteam.md" "$p_again" \
  && ok "a plan rewritten after its review names that review" \
  || bad "a plan rewrite did not notice its existing review"
has "plan-redteam-2.md" "$p_again" \
  && ok "a plan's second review keeps the plan key" \
  || bad "a plan's second review would drop the plan key"

raw "$RSPEC" "$NO" | jq -e . >/dev/null 2>&1 \
  && ok "rewrite output is valid JSON" \
  || bad "rewrite output is not valid JSON"
rm -rf "$R"

echo "== shape =="

raw "$SPEC" "$NO" | jq -e . >/dev/null 2>&1 \
  && ok "spec output is valid JSON" \
  || bad "spec output is not valid JSON"

raw "$PLAN" "$NO" | jq -e . >/dev/null 2>&1 \
  && ok "plan output is valid JSON" \
  || bad "plan output is not valid JSON"

w="$(ctx "$WINPLAN" "$NO")"
has "RED-TEAM GATE (plan)" "$w" \
  && ok "a Windows backslash path still matches the plan gate" \
  || bad "backslash path did not match"

echo "== round balance =="

# Added 2026-11-04 from two projects' memories: later
# red-team rounds drifted into objections about downstream consumers while still costing a
# full round. The user wants the nagging kept while it improves the code, so the rule is a
# stop condition on substance, not a cap on rounds.
for f in "$SPEC" "$PLAN"; do
  b="$(ctx "$f" "$NO")"
  has "ROUND BALANCE" "$b" && has "two consecutive rounds" "$b"     && ok "$(basename "$f") carries the round-balance stop rule"     || bad "$(basename "$f") lacks the round-balance stop rule"
done

echo "-- $pass passed, $fail failed"
[ "$fail" -eq 0 ]
