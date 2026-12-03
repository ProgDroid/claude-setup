#!/usr/bin/env bash
# Tests: check public-sweep, check ci, candidates.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# mkgh <dir> <stdout> <exit>: a stub gh that prints <stdout> and exits <exit>
mkgh() {
  mkdir -p "$1"
  printf '#!/usr/bin/env bash\nprintf "%%s\n" "%s"\nexit %s\n' "$2" "$3" > "$1/gh"
  chmod +x "$1/gh"
}
sweep() { (stub_path "$STUB"; bash "$RITUAL" check public-sweep "$1"); }
st() { jq -r '.status' <<<"$1"; }

r="$(mkrepo)"
STUB="$TMPROOT/stub-public"; mkgh "$STUB" PUBLIC 0
out="$(sweep "$r")"; [ "$(st "$out")" = present ] && [ "$(jq -r .id <<<"$out")" = public-sweep ] && ok "public_present" || bad "public_present: $out"
STUB="$TMPROOT/stub-private"; mkgh "$STUB" PRIVATE 0
out="$(sweep "$r")"; [ "$(st "$out")" = absent ] && ok "private_absent" || bad "private_absent: $out"
STUB="$TMPROOT/stub-internal"; mkgh "$STUB" INTERNAL 0
out="$(sweep "$r")"; [ "$(st "$out")" = absent ] && ok "internal_absent" || bad "internal_absent: $out"
STUB="$TMPROOT/stub-err"; mkgh "$STUB" "" 1
out="$(sweep "$r")"; [ "$(st "$out")" = unknown ] && ok "gh_error_unknown" || bad "gh_error_unknown: $out"
STUB="$TMPROOT/stub-err-public"; mkgh "$STUB" PUBLIC 1
out="$(sweep "$r")"; [ "$(st "$out")" = unknown ] && ok "gh_nonzero_with_public_text_unknown" || bad "gh_nonzero_public: $out"
STUB="$TMPROOT/stub-empty"; mkgh "$STUB" "" 0
out="$(sweep "$r")"; [ "$(st "$out")" = unknown ] && ok "gh_empty_output_unknown" || bad "gh_empty: $out"
STUB="$TMPROOT/stub-weird"; mkgh "$STUB" "SOMETHING" 0
out="$(sweep "$r")"; [ "$(st "$out")" = unknown ] && ok "gh_unknown_value_unknown" || bad "gh_weird: $out"
# No gh by any route: a PATH of only the tools check public-sweep runs (dirname, git, jq, base64).
# Not path_without gh: on CI gh shares /usr/bin with bash. The control proves gh is really unreachable.
NOGH="$(sealed_bin "$TMPROOT/sealed-no-gh" dirname git jq base64)" || NOGH=""
if [ -n "$NOGH" ] && ! PATH="$NOGH" command -v gh >/dev/null 2>&1; then
  out="$(PATH="$NOGH" "$ABS_BASH" "$RITUAL" check public-sweep "$r")"
  [ "$(st "$out")" = unknown ] && [ "$(jq -r .detail <<<"$out")" = "gh not installed; visibility not checked" ] \
    && ok "gh_missing_unknown" || bad "gh_missing_unknown: $out"
else
  bad "gh_missing_unknown: could not build a gh-free PATH (control)"
fi
# gh must run from inside the repo
mkdir -p "$TMPROOT/stub-pwd"
printf '#!/usr/bin/env bash\ncase "$PWD" in *"ritual fixtures"*) echo PUBLIC;; *) echo PRIVATE;; esac\n' > "$TMPROOT/stub-pwd/gh"; chmod +x "$TMPROOT/stub-pwd/gh"
out="$(cd "$TMPROOT" && stub_path "$TMPROOT/stub-pwd" && bash "$RITUAL" check public-sweep "$r")"
[ "$(st "$out")" = present ] && ok "gh_runs_inside_repo" || bad "gh_runs_inside_repo: $out"

# --- ci
r="$(mkrepo)"
out="$(bash "$RITUAL" check ci "$r")"; [ "$(st "$out")" = absent ] && [ "$(jq -r .id <<<"$out")" = ci ] && ok "ci_absent" || bad "ci_absent: $out"
mkdir -p "$r/.github/workflows"; echo x > "$r/.github/workflows/readme.txt"
out="$(bash "$RITUAL" check ci "$r")"; [ "$(st "$out")" = absent ] && ok "ci_non_yaml_absent" || bad "ci_non_yaml: $out"
echo "on: push" > "$r/.github/workflows/ci.yml"
out="$(bash "$RITUAL" check ci "$r")"; [ "$(st "$out")" = present ] && ok "ci_present_yml" || bad "ci_present_yml: $out"
r="$(mkrepo)"; mkdir -p "$r/.github/workflows"; echo "on: push" > "$r/.github/workflows/b.yaml"
out="$(bash "$RITUAL" check ci "$r")"; [ "$(st "$out")" = present ] && ok "ci_present_yaml" || bad "ci_present_yaml: $out"

# --- candidates
cand() { bash "$RITUAL" candidates "$1"; }
r="$(mkrepo)"
out="$(cand "$r")"; [ "$out" = '{"items":[]}' ] || [ "$(jq -c . <<<"$out")" = '{"items":[]}' ] && ok "candidates_empty" || bad "candidates_empty: $out"

r="$(mkrepo)"
mkdir -p "$r/docs/superpowers/plans" "$r/src"
printf '# Plan\n- [x] done thing\n- [ ] write the parser\n' > "$r/docs/superpowers/plans/p.md"
printf 'int x;\n// TODO: handle overflow\n' > "$r/src/a.c"
git -C "$r" add -A; git -C "$r" commit -q -m c
out="$(cand "$r")"
want='{"items":[{"text":"write the parser","source":"docs/superpowers/plans/p.md:3"},{"text":"handle overflow","source":"src/a.c:2"}]}'
[ "$(jq -c . <<<"$out")" = "$want" ] && ok "candidates_from_plan_and_todo" || bad "candidates_from_plan_and_todo: $out"

echo '// TODO: untracked thing' > "$r/untracked.c"
mkdir -p "$r/docs/plans"; echo '- [ ] untracked plan item' > "$r/docs/plans/u.md"
out="$(cand "$r")"
[ "$(jq -c . <<<"$out")" = "$want" ] && ok "candidates_skip_untracked" || bad "candidates_skip_untracked: $out"
echo 'ign.c' > "$r/.gitignore"; echo '// FIXME ignored' > "$r/ign.c"
out="$(cand "$r")"; [ "$(jq -c . <<<"$out")" = "$want" ] && ok "candidates_skip_ignored" || bad "candidates_skip_ignored: $out"

# FIXME without colon, trimming, spaced path, deeper plans dir, dedupe, Open section
r="$(mkrepo)"
mkdir -p "$r/docs/a/b/plans" "$r/my dir"
printf -- '- [ ] shared item\n  - [ ]   nested item  \n' > "$r/docs/a/b/plans/x.md"
printf '# x FIXME   spaced   \n' > "$r/my dir/f.txt"
printf '# Notes\n- not open\n## Open questions\n- first open\n* second open\n- [ ] shared item\n- [x] closed one\n\ntext line\n## Done\n- not this\n' > "$r/docs/n.md"
git -C "$r" add -A; git -C "$r" commit -q -m c
out="$(cand "$r")"
# order is by source path then line: docs/a/b/plans/x.md sorts before docs/n.md
want='{"items":[{"text":"shared item","source":"docs/a/b/plans/x.md:1"},{"text":"nested item","source":"docs/a/b/plans/x.md:2"},{"text":"first open","source":"docs/n.md:4"},{"text":"second open","source":"docs/n.md:5"},{"text":"spaced","source":"my dir/f.txt:1"}]}'
[ "$(jq -c . <<<"$out")" = "$want" ] && ok "candidates_open_sections_dedupe_order_spaces" || bad "candidates_mix: $out"

# cap at 50
r="$(mkrepo)"
for i in $(seq 1 60); do echo "// TODO item $i"; done > "$r/many.c"
git -C "$r" add -A; git -C "$r" commit -q -m c
out="$(cand "$r")"
[ "$(jq '.items|length' <<<"$out")" = 50 ] && [ "$(jq -r '.items[0].text' <<<"$out")" = "item 1" ] && ok "candidates_cap_50" || bad "candidates_cap: $(jq '.items|length' <<<"$out")"

# binary files skipped
r="$(mkrepo)"; printf 'TODO bin\0\0data' > "$r/b.bin"; git -C "$r" add -A; git -C "$r" commit -q -m c
out="$(cand "$r")"; [ "$(jq '.items|length' <<<"$out")" = 0 ] && ok "candidates_skip_binary" || bad "candidates_binary: $out"

# --- noise filters (word boundary + comment marker, vendored paths, length)
r="$(mkrepo)"; mkdir -p "$r/vendor/x" "$r/src" "$r/docs"
printf 'TODOs: none\nTODO_LIST = 1\nMY_FIXME = 2\n// TODO: real\n/* FIXME block */\n * TODO star line\n-- TODO sql\nx = 1 ; TODO semi\n<!-- TODO html -->\nplain TODO prose\n// TODOs: none\n// TODO_LIST = 1\n// MY_FIXME x\n' > "$r/src/a.c"
printf '// TODO: vendored\n' > "$r/vendor/x/v.c"
printf '// TODO: minified\n' > "$r/src/app.min.js"
printf '// TODO: lockfile\n' > "$r/pkg.lock"
printf '// TODO: in dist\n' > "$r/src/dist.c"; mkdir -p "$r/dist"; printf '// TODO: dist file\n' > "$r/dist/o.js"
printf '// TODO: %0300d\n' 0 > "$r/src/long.c"
printf 'We have TODOs: none here.\nA TODO in prose.\n- TODO list item\n<!-- FIXME html comment -->\n' > "$r/docs/n.md"
git -C "$r" add -A; git -C "$r" commit -q -m c
out="$(cand "$r")"
got="$(jq -c '[.items[]|.text+"@"+.source]' <<<"$out")"
want='["list item@docs/n.md:3","html comment@docs/n.md:4","real@src/a.c:4","block@src/a.c:5","star line@src/a.c:6","sql@src/a.c:7","semi@src/a.c:8","html@src/a.c:9","in dist@src/dist.c:1"]'
# note: FIXME html comment text is "html comment"; "FIXME block */" strips the closer
[ "$got" = "$want" ] && ok "candidates_word_boundary_markers_and_excludes" || bad "candidates_noise: $got"

# Open-section matching and fences, numbered items
r="$(mkrepo)"; mkdir -p "$r/docs"
printf '## Opening notes\n- not open\n## Open\n1. numbered one\n- bullet two\n```\n## Done\n```\n- still open\n## Open questions\n- third\n## Closed\n- no\n' > "$r/docs/o.md"
git -C "$r" add -A; git -C "$r" commit -q -m c
out="$(cand "$r")"
[ "$(jq -c '[.items[].text]' <<<"$out")" = '["numbered one","bullet two","still open","third"]' ] \
  && ok "candidates_open_exact_heading_fences_numbered" || bad "candidates_open: $out"

# Shipped-plan noise and the sources the real open work lives in (switchboard, 2026-10-19: 50 items,
# every one a "- [ ] **Step N: ...**" line of a finished plan; the open work sat in records under
# Deferred/Backlog headings and in acceptance/*-result.md under "Still open").
r="$(mkrepo)"; mkdir -p "$r/docs/superpowers/plans" "$r/docs/superpowers/records" "$r/acceptance"
printf '# Plan\n- [ ] **Step 1: Run the tests**\n- [ ]   **Step 2:** Commit\n- [ ] Wire the parser\n' > "$r/docs/superpowers/plans/p.md"
printf '# Record\n- not open\n## Deferred\n- retry on 429\n### Backlog\n- dark mode\n## Shipped\n- no\n' > "$r/docs/superpowers/records/r.md"
printf '# Result\n## Still open\n- flaky timer test\n## Passed\n- no\n' > "$r/acceptance/x-result.md"
printf '## Still open\n- not a result file\n' > "$r/acceptance/notes.md"
git -C "$r" add -A; git -C "$r" commit -q -m c
out="$(cand "$r")"
got="$(jq -c '[.items[]|.text+"@"+.source]' <<<"$out")"
want='["flaky timer test@acceptance/x-result.md:3","Wire the parser@docs/superpowers/plans/p.md:4","retry on 429@docs/superpowers/records/r.md:4","dark mode@docs/superpowers/records/r.md:6"]'
[ "$got" = "$want" ] && ok "candidates_skip_plan_steps_read_deferred_backlog_still_open" || bad "candidates_sources: $got"

# Work Beads already tracks (sb 20261203-2109, cotrip on 2026-12-03: 20 of 50 items named a bead id,
# and a closeout's open list sat under a "Seeded into beads" note). An item naming an existing bead
# id is dropped, and so is a section whose heading or note says it was seeded into beads, wherever
# the note stands in it. A "not beaded" note and an id Beads does not hold are kept.
r="$(mkrepo)"; mkdir -p "$r/docs" "$r/src" "$r/.beads"
printf '%s\n' '{"_type":"issue","id":"proj-a1b","title":"x"}' 'not json' '{"_type":"issue","id":"proj-k0.1","title":"y"}' > "$r/.beads/issues.jsonl"
printf '%s\n' '## Open work' '- **Filed:** `proj-a1b`: thing one' '- slice two (`proj-k0.1`);' '- `proj-zzz`: an id Beads does not hold' '- untracked gap' \
  '## Backlog' '> **Seeded into beads 2026-10-01.** Everything below lives in bd.' '- seeded one' '- seeded two' \
  '## Still open' '- trailing seeded one' 'All of the above were seeded into beads.' \
  '## Deferred' 'These are not beaded.' '- kept deferred minor' > "$r/docs/r.md"
printf '// TODO(proj-a1b): later\n// TODO: keep this one\n' > "$r/src/a.c"
git -C "$r" add -A; git -C "$r" commit -q -m c
out="$(cand "$r")"
got="$(jq -c '[.items[].text]' <<<"$out")"
want='["`proj-zzz`: an id Beads does not hold","untracked gap","kept deferred minor","keep this one"]'
[ "$got" = "$want" ] && ok "candidates_drop_bead_ids_and_seeded_sections" || bad "candidates_beads: $got"
[ "$(jq -c .dropped <<<"$out")" = '{"bead_id":3,"seeded":3}' ] && ok "candidates_report_what_they_dropped" || bad "candidates_dropped: $(jq -c .dropped <<<"$out")"
rm -rf "$r/.beads"; git -C "$r" add -A; git -C "$r" commit -q -m nobeads
out="$(cand "$r")"
jq -e '[.items[].text] | index("untracked gap") and (map(select(test("proj-a1b"))) | length) == 2' <<<"$out" >/dev/null \
  && ok "control_without_beads_no_id_is_dropped" || bad "candidates_nobeads: $out"

# gh timeout. Good = the 10 s timeout plus overhead; bad = the stub's 120 s. The 35 s bound sits
# near their geometric mean, so neither a loaded machine nor a lost timeout lands on the wrong side.
r="$(mkrepo)"; mkdir -p "$TMPROOT/stub-slow"
printf '#!/usr/bin/env bash\nexec sleep 120\n' > "$TMPROOT/stub-slow/gh"; chmod +x "$TMPROOT/stub-slow/gh"
t0=$SECONDS; out="$(stub_path "$TMPROOT/stub-slow"; bash "$RITUAL" check public-sweep "$r")"; el=$((SECONDS - t0))
[ "$(st "$out")" = unknown ] && [ "$(jq -r .detail <<<"$out")" = "gh timed out" ] && [ "$el" -lt 35 ] \
  && ok "gh_timeout_unknown_fast (${el}s)" || bad "gh_timeout: ${el}s $out"

# run_timeout with neither timeout(1) nor gtimeout on PATH, as on stock macOS: the bash watchdog.
# common.sh is sourced before PATH narrows to a dir holding only a sleep wrapper (the watchdog's
# one external), and the commands run by absolute path.
SLEEP="$(command -v sleep)"; BASHX="$(command -v bash)"; nt="$TMPROOT/no timeout bin"; mkdir -p "$nt"
printf '#!%s\nexec %q "$@"\n' "$BASHX" "$SLEEP" > "$nt/sleep"; chmod +x "$nt/sleep"
res="$( . "$SKILL_DIR/lib/common.sh"; PATH="$nt"
  impl="$(command -v timeout || command -v gtimeout || echo none)"
  t0=$SECONDS; run_timeout 2 "$SLEEP" 120; rc=$?; echo "$impl $rc $((SECONDS - t0))" )"
read -r impl rc el <<<"$res"
# good ~2 s, bad 120 s (the sleep never stopped)
[ "$impl" = none ] && [ "$rc" = 124 ] && [ "$el" -lt 20 ] && ok "run_timeout_without_timeout_bin_stops_and_says_124 (${el}s)" \
  || bad "watchdog timeout: impl=$impl rc=$rc ${el}s"
t0=$SECONDS
out="$( . "$SKILL_DIR/lib/common.sh"; PATH="$nt"; run_timeout 30 "$BASHX" -c 'echo hi; exit 3' )"; rc=$?; el=$((SECONDS - t0))
# good ~1 s; a watchdog holding the $(...) open makes it the full 30 s
[ "$out" = hi ] && [ "$rc" = 3 ] && [ "$el" -lt 10 ] && ok "run_timeout_without_timeout_bin_passes_output_and_status (${el}s)" \
  || bad "watchdog passthrough: out=$out rc=$rc ${el}s"

# Residual race: the watchdog sends TERM, then is itself killed before it can exit 124 (the cmd
# returns on that TERM and the caller kills the watchdog). A kill() override, inherited by the
# watchdog subshell, widens the window between its TERM and its exit. It must still report 124.
res="$( . "$SKILL_DIR/lib/common.sh"
  kill() { builtin kill "$@"; local r=$?; [ "$1" = -TERM ] && sleep 2; return $r; }
  _watchdog_timeout 1 sleep 5; echo "$?"; unset -f kill )"
[ "$res" = 124 ] && ok "watchdog_cannot_be_killed_after_it_fires_says_124" || bad "watchdog race: rc=$res (want 124)"
t0=$SECONDS
res="$( . "$SKILL_DIR/lib/common.sh"
  kill() { builtin kill "$@"; local r=$?; [ "$1" = -TERM ] && sleep 2; return $r; }
  _watchdog_timeout 5 true; echo "$?"; unset -f kill )"; el=$((SECONDS - t0))
[ "$res" = 0 ] && [ "$el" -lt 4 ] && ok "watchdog_cmd_beats_clock_says_0_under_kill_override (${el}s)" || bad "watchdog beat: rc=$res ${el}s"

# non-repo
bash "$RITUAL" candidates "$TMPROOT" >/dev/null 2>&1; [ $? -eq 2 ] && ok "candidates_requires_repo" || bad "candidates_requires_repo"
finish
