#!/usr/bin/env bash
# test-learn-formats.sh: the file contract of the `learn` skill (core/skills/learn/formats.md).
#
# Run:          bash core/tests/test-learn-formats.sh
#               every fixture under core/tests/learn-fixtures/: good/ must pass, each bad/<case>/ must
#               fail with its reason keyword.
# Check a real subject:
#               bash core/tests/test-learn-formats.sh --check <subject-dir>
#               one "FAIL: <file>: <reason>" line per problem.
# Both modes print "REAL_EXIT=<0|1>" as the last line. bash 4.4+ only: it runs under Windows Git Bash.
#
# The checks start no external process. One costs tens of milliseconds under Git Bash, and --check runs
# after every session over every record: a fork per field took 14 s on a subject with four records.
set -uo pipefail

problems=0
fail_line() { echo "FAIL: $1: $2"; problems=$((problems + 1)); }

# load <file>: BODY = its lines without CRs and trailing blanks (CRLF checkouts on Windows are normal).
load() {
  local i l
  mapfile -t BODY < "$1"
  for i in "${!BODY[@]}"; do
    l="${BODY[i]//$'\r'/}"
    BODY[i]="${l%"${l##*[!$' \t']}"}"
  done
}
# load_fm <file>: load it; FM = the lines between the first two '---' lines; PROBLEM = why that block
# is unusable, or nothing.
load_fm() {
  local i
  FM=(); PROBLEM=""
  load "$1"
  case "${BODY[0]:-}" in
    $'\xef\xbb\xbf'*) PROBLEM="starts with a BOM; save it as UTF-8 without BOM"; return ;;
    "---") ;;
    *) PROBLEM="no frontmatter (line 1 must be ---)"; return ;;
  esac
  for ((i = 1; i < ${#BODY[@]}; i++)); do
    [ "${BODY[i]}" = "---" ] && return
    FM+=("${BODY[i]}")
  done
  PROBLEM="no closing --- line"
}
# get <key>: VAL = the scalar value of a top-level key in FM, empty when absent.
get() {
  local l
  VAL=""
  for l in "${FM[@]}"; do
    case "$l" in "$1: "*) VAL="${l#"$1: "}"; return ;; esac
  done
}

SHAPES=" teach-quiz-exercise conversation critique analysis "
is_int() { [[ "$1" =~ ^(0|[1-9][0-9]*)$ ]]; }   # no leading zeros: bash reads 058 as bad octal
# is_date <YYYY-MM-DD>: a real calendar date.
is_date() {
  [[ "$1" =~ ^([0-9]{4})-([0-9]{2})-([0-9]{2})$ ]] || return 1
  local y=$((10#${BASH_REMATCH[1]})) m=$((10#${BASH_REMATCH[2]})) d=$((10#${BASH_REMATCH[3]})) max
  [ "$m" -ge 1 ] && [ "$m" -le 12 ] && [ "$d" -ge 1 ] || return 1
  case "$m" in 4|6|9|11) max=30 ;; 2) max=28; { [ $((y % 4)) -eq 0 ] && [ $((y % 100)) -ne 0 ]; } || [ $((y % 400)) -eq 0 ] && max=29 ;; *) max=31 ;; esac
  [ "$d" -le "$max" ]
}

# load_tracks: T_ID, T_SHARE, T_SHAPES from the tracks list in FM; IDS = " id id ".
load_tracks() {
  local l in_t=0 n=-1
  local re_id='^  - id:[[:blank:]]*(.*)$' re_share='^    share:[[:blank:]]+([^[:blank:]]+)' re_shapes='^    shapes:[[:blank:]]*(.*)$'
  T_ID=(); T_SHARE=(); T_SHAPES=(); IDS=" "
  for l in "${FM[@]}"; do
    case "$l" in
      "tracks:"*) in_t=1; continue ;;
      [!\ ]*) in_t=0 ;;
    esac
    [ "$in_t" -eq 1 ] || continue
    if [[ "$l" =~ $re_id ]]; then
      n=$((n + 1)); T_ID[n]="${BASH_REMATCH[1]}"; T_SHARE[n]=""; T_SHAPES[n]=""; IDS="$IDS${T_ID[n]} "
    elif [ "$n" -lt 0 ]; then continue
    elif [[ "$l" =~ $re_share ]]; then T_SHARE[n]="${BASH_REMATCH[1]}"
    elif [[ "$l" =~ $re_shapes ]]; then
      l="${BASH_REMATCH[1]}"
      case "$l" in "["*"]") l="${l//[$' \t']/}"; l="${l#[}"; T_SHAPES[n]="${l%]}" ;; *) T_SHAPES[n]="!block" ;; esac
    fi
  done
}

# check_learning <learning.md>: also leaves IDS set for the other checks.
check_learning() {
  local f="$1" l i sum=0 id share shapes sh seen=" "
  T_ID=(); IDS=" "
  load_fm "$f"; [ -z "$PROBLEM" ] || { fail_line "$f" "$PROBLEM"; return; }
  load_tracks
  get learn_schema; [ "$VAL" = "1" ] || fail_line "$f" "learn_schema is not 1"
  get subject; [ -n "$VAL" ] || fail_line "$f" "subject missing"
  get weekly_min; is_int "$VAL" || fail_line "$f" "weekly_min missing or not a whole number"
  get commit; [ "$VAL" = "true" ] || [ "$VAL" = "false" ] || fail_line "$f" "commit must be true or false"
  for l in "${FM[@]}"; do
    case "$l" in "- id:"*) fail_line "$f" "track items must be indented two spaces under tracks: (  - id: ...)"; break ;; esac
  done
  for i in "${!T_ID[@]}"; do
    id="${T_ID[i]}"; share="${T_SHARE[i]}"; shapes="${T_SHAPES[i]}"
    [[ "$id" =~ ^[a-z0-9][a-z0-9-]*$ ]] || fail_line "$f" "track id '$id': only lower-case letters, digits and hyphens are allowed (characters)"
    case "$seen" in *" $id "*) fail_line "$f" "duplicate track id $id" ;; esac
    seen="$seen$id "
    if is_int "$share"; then sum=$((sum + share)); else fail_line "$f" "track $id: share missing or not a whole number"; fi
    if [ "$shapes" = "!block" ]; then fail_line "$f" "track $id: shapes must be a flow list on one line, like [a, b]"; continue; fi
    [ -n "$shapes" ] || fail_line "$f" "track $id: no shapes"
    for sh in ${shapes//,/ }; do
      case "$SHAPES" in *" $sh "*) ;; *) fail_line "$f" "track $id: unknown shape $sh" ;; esac
    done
  done
  [ "${#T_ID[@]}" -gt 0 ] || { fail_line "$f" "no tracks"; return; }
  [ "$sum" -eq 100 ] || fail_line "$f" "shares sum to $sum, not 100"
}

RECORD_KEYS="learn_schema date track topic shape origin questions correct partial missed"
check_record() {
  local f="$1" v k line base keys="" dup="" q c p m
  load_fm "$f"; [ -z "$PROBLEM" ] || { fail_line "$f" "$PROBLEM"; return; }
  for line in "${FM[@]}"; do
    [ -z "$line" ] && continue
    if [[ "$line" =~ ^([a-z_]*): ]]; then
      k="${BASH_REMATCH[1]}"
      case " $keys" in *" $k "*) dup="$dup$k " ;; esac
      keys="$keys$k "
    fi
    [[ "$line" =~ ^[a-z_]+:\ [^\ ] ]] || { fail_line "$f" "line '$line': write 'key: value' at the start of the line, one space after the colon (spacing)"; continue; }
    v="${line#*: }"
    case "$v" in \"*|\'*) fail_line "$f" "${line%%:*}: value is quoted; write it bare" ;; esac
    case "$v" in *" #"*) fail_line "$f" "${line%%:*}: inline comment; frontmatter values take no comments" ;; esac
  done
  [ -z "$dup" ] || fail_line "$f" "duplicate key: ${dup% }"
  [ "$keys" = "$RECORD_KEYS " ] || fail_line "$f" "keys must be exactly, in order: $RECORD_KEYS (found: ${keys% })"
  get learn_schema; [ "$VAL" = "1" ] || fail_line "$f" "learn_schema is not 1"
  get date
  if is_date "$VAL"; then
    base="${f##*/}"; [ "${base:0:10}" = "$VAL" ] || fail_line "$f" "filename date ${base:0:10} differs from date $VAL"
  else fail_line "$f" "date missing or not a real YYYY-MM-DD: '$VAL'"; fi
  get track; case "$IDS" in *" $VAL "*) ;; *) fail_line "$f" "unknown track '$VAL'" ;; esac
  get topic; [ -n "$VAL" ] || fail_line "$f" "topic missing"
  get shape; case "$SHAPES" in *" $VAL "*) ;; *) fail_line "$f" "unknown shape '$VAL'" ;; esac
  get origin; [ "$VAL" = "session" ] || [ "$VAL" = "recorded" ] || fail_line "$f" "origin must be session or recorded: '$VAL'"
  for k in questions correct partial missed; do
    get "$k"; is_int "$VAL" || { fail_line "$f" "counts: $k missing or not a whole number"; return; }
  done
  get questions; q="$VAL"; get correct; c="$VAL"; get partial; p="$VAL"; get missed; m="$VAL"
  [ $((c + p + m)) -eq "$q" ] || fail_line "$f" "counts: correct + partial + missed = $((c + p + m)), questions = $q"
}

check_topics() {
  local f="$1" line id
  load "$f"
  for line in "${BODY[@]}"; do
    case "$line" in
      "## "*) id="${line#"## "}"; id="${id%%:*}"
              case "$IDS" in *" $id "*) ;; *) fail_line "$f" "heading '$line' names no track in learning.md" ;; esac ;;
      "- "*) case "${line##*: }" in
               "not started"|covered|solid) ;;
               *) fail_line "$f" "topic '$line': status must be not started, covered or solid" ;;
             esac ;;
    esac
  done
}

check_revisit() {
  local f="$1" line cleared=0
  load "$f"
  for line in "${BODY[@]}"; do
    case "$line" in
      "## Cleared") cleared=1 ;;
      "- [X] "*) fail_line "$f" "use lower-case [x]: $line" ;;
      "- [ ] "*) [ "$cleared" -eq 0 ] || fail_line "$f" "open item under ## Cleared: $line"
                 [[ "$line" =~ \ [01]/2$ ]] || fail_line "$f" "open item without a 0/2 or 1/2 streak: $line" ;;
      "- [x] "*) [ "$cleared" -eq 1 ] || fail_line "$f" "cleared item above ## Cleared: $line"
                 [[ "$line" =~ \ 2/2$ ]] || fail_line "$f" "cleared item without a 2/2 streak: $line" ;;
    esac
  done
}

# check_subject <dir>: every check on one subject; returns the number of problems found.
check_subject() {
  local dir="$1" f
  problems=0
  if [ ! -f "$dir/learning.md" ]; then fail_line "$dir/learning.md" "missing"; return "$problems"; fi
  check_learning "$dir/learning.md"
  for f in "$dir"/sessions/*.md; do [ -e "$f" ] && check_record "$f"; done
  if [ -f "$dir/topics.md" ]; then check_topics "$dir/topics.md"; else fail_line "$dir/topics.md" "missing"; fi
  if [ -f "$dir/revisit.md" ]; then check_revisit "$dir/revisit.md"; else fail_line "$dir/revisit.md" "missing"; fi
  return "$problems"
}

if [ "${1:-}" = "--check" ]; then
  if [ -z "${2:-}" ] || [ ! -d "$2" ]; then echo "FAIL: --check needs a subject directory"; echo "REAL_EXIT=1"; exit 1; fi
  check_subject "$2"
  if [ "$problems" -eq 0 ]; then echo "OK: $2"; echo "REAL_EXIT=0"; exit 0; fi
  echo "REAL_EXIT=1"; exit 1
fi
# A shell error inside the block above (it should not happen) must never fall through into the suite.
if [ "${1:-}" = "--check" ]; then echo "FAIL: --check stopped on an error"; echo "REAL_EXIT=1"; exit 1; fi

FIX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/learn-fixtures"
ran=0; failed=0
ok()  { echo "  PASS: $1"; ran=$((ran + 1)); }
bad() { echo "  FAIL: $1"; ran=$((ran + 1)); failed=$((failed + 1)); }

# A missing fixture is a failure, never a skip: a skipped case is a test that cannot fail.
if [ ! -d "$FIX/good" ]; then
  bad "fixture missing: $FIX/good"
else
  out="$(check_subject "$FIX/good")"; rc=$?
  if [ "$rc" -eq 0 ] && [ -z "$out" ]; then ok "good passes"; else bad "good: exit $rc: $out"; fi
  # --check on a clean subject says so before REAL_EXIT, so a silent run is never mistaken for a pass.
  out="$(bash "${BASH_SOURCE[0]}" --check "$FIX/good")"
  if printf '%s\n' "$out" | tail -2 | head -1 | grep -Fq -- "OK: $FIX/good"; then ok "--check prints OK on a clean subject"
  else bad "--check on good: expected an 'OK: <dir>' line before REAL_EXIT, got: $out"; fi
fi

# Variants of good/ made at run time (a committed CRLF fixture would be normalised by .gitattributes).
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
if [ -d "$FIX/good" ]; then
  cp -r "$FIX/good" "$TMP/crlf"
  for f in "$TMP"/crlf/*.md "$TMP"/crlf/sessions/*.md; do sed -i 's/$/\r/' "$f"; done
  sed -i '1s/^---\r$/--- \r/' "$TMP/crlf/learning.md"
  out="$(check_subject "$TMP/crlf")"; rc=$?
  if [ "$rc" -eq 0 ] && [ -z "$out" ]; then ok "CRLF files and a trailing space after --- pass"; else bad "crlf: exit $rc: $out"; fi

  cp -r "$FIX/good" "$TMP/zero-share"
  sed -i 's/share: 50/share: 60/; s/share: 10/share: 0/' "$TMP/zero-share/learning.md"
  out="$(check_subject "$TMP/zero-share")"; rc=$?
  if [ "$rc" -eq 0 ] && [ -z "$out" ]; then ok "a retired track kept at share 0 passes"; else bad "zero-share: exit $rc: $out"; fi

  for name in topics revisit; do
    cp -r "$FIX/good" "$TMP/no-$name"; rm "$TMP/no-$name/$name.md"
    out="$(check_subject "$TMP/no-$name")"; rc=$?
    if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -Fq -- "$name.md: missing"; then ok "a subject without $name.md fails"
    else bad "no-$name: exit $rc: ${out:-<no output>}"; fi
  done

  # --check must end in its own verdict, never fall through into the fixture suite.
  out="$(bash "${BASH_SOURCE[0]}" --check "$FIX/bad/leading-zero" 2>&1)"; rc=$?
  if [ "$rc" -eq 1 ] && ! printf '%s' "$out" | grep -Fq -- "ran "; then ok "--check on a bad subject exits 1 without running the suite"
  else bad "--check bad/leading-zero: exit $rc: $out"; fi
fi

# case:reason keyword the output must contain
cases="shares-90:shares duplicate-track-id:duplicate record-no-date:date record-date-ddmm:date
schema-2:learn_schema record-unknown-track:track counts-mismatch:counts revisit-no-streak:streak
revisit-streak-3:streak bad-shape:shape bad-origin:origin leading-zero:whole
record-impossible-date:date record-no-space:spacing record-duplicate-key:duplicate record-extra-key:keys
record-reordered:keys record-no-closing:closing record-filename-date:filename record-bom:BOM
record-quoted:quoted record-comment:comment shapes-block:flow tracks-zero-indent:indented
track-id-charset:characters topics-bad-status:status topics-unknown-track:heading
revisit-capital-x:lower-case revisit-open-under-cleared:Cleared"
for c in $cases; do
  name="${c%%:*}"; kw="${c#*:}"
  if [ ! -d "$FIX/bad/$name" ]; then bad "fixture missing: bad/$name"; continue; fi
  out="$(check_subject "$FIX/bad/$name")"; rc=$?
  if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq -- "$kw"; then ok "bad/$name fails on $kw"
  else bad "bad/$name: expected a failure naming '$kw', got exit $rc: ${out:-<no output>}"; fi
done

echo "ran $ran, failed $failed"
if [ "$failed" -eq 0 ] && [ "$ran" -gt 0 ]; then echo "REAL_EXIT=0"; exit 0; fi
echo "REAL_EXIT=1"; exit 1
