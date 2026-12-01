#!/usr/bin/env bash
# Tests: gitleaks-rules step (check gitleaks-rules, fix gitleaks-rules) against the stub gitleaks
# every end-to-end run uses (make_tool_stubs) and, when it is installed, the real one.
#
# Why the step exists (sb note 20261018-819e): gitleaks 8.30.1's default rules miss Anthropic keys
# shaped sk-ant-usr01-... (106 characters). Each shape is proved on its own scan, and the proof
# names the RuleID that fired per shape, never a total count of leaks.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

make_tool_stubs "$TMPROOT"
NOGL="$(path_without gitleaks)"
S() { tool_run bash "$RITUAL" "$@"; }
N() { ( PATH="$NOGL"; LOCALAPPDATA="$(cygpath -w "$EMPTY_LA" 2>/dev/null || printf '%s' "$EMPTY_LA")"; export PATH LOCALAPPDATA; bash "$RITUAL" "$@" ); }
st() { jq -r .status <<<"$1" | tr -d '\r'; }
dt() { jq -r .detail <<<"$1" | tr -d '\r'; }
wr() { jq -c .wrote <<<"$1" | tr -d '\r'; }
HOUSE="$SKILL_DIR/house/gitleaks.toml"
same_as_house() { [ "$(tr -d '\r' < "$1" | sha256sum | cut -d' ' -f1)" = "$(tr -d '\r' < "$HOUSE" | sha256sum | cut -d' ' -f1)" ]; }
bytes() { sha256sum < "$1" | cut -d' ' -f1; }

echo "== source hygiene =="
# The proof keys are assembled at runtime; a contiguous fake key in this repo would trip its own
# scan (and anyone else's). Control: the pattern finds a key the step itself builds.
KEYPAT='sk-ant-[a-z]+[0-9]*-[A-Za-z0-9_-]{80}'
( . "$SKILL_DIR/lib/common.sh"; . "$SKILL_DIR/lib/gitleaksrules.sh"; _gr_keys ) > "$TMPROOT/keys.txt"
ctl="$(grep -cE "$KEYPAT" "$TMPROOT/keys.txt")"
hits="$(grep -rEl "$KEYPAT" "$SKILL_DIR" | wc -l | tr -d ' ')"
[ "$ctl" = 3 ] && [ "$hits" = 0 ] && ok "no_contiguous_anthropic_key_in_source" \
  || bad "no_contiguous_anthropic_key_in_source: control=$ctl hits=$hits"
[ "$(cut -f1 "$TMPROOT/keys.txt" | paste -sd' ' -)" = 'api03 admin01 usr01' ] \
  && [ "$(awk -F '\t' '$1 == "usr01" { print length($2) }' "$TMPROOT/keys.txt")" = 106 ] \
  && ok "proof_keys_one_per_shape_usr_is_106_chars" || bad "keys: $(cut -f1 "$TMPROOT/keys.txt" | paste -sd' ' -)"

echo "== no gitleaks =="
r="$(mkrepo nogl)"
out="$(N check gitleaks-rules "$r")"
[ "$(st "$out")" = absent ] && [[ "$(dt "$out")" == *"no .gitleaks.toml"* ]] \
  && ok "no_config_is_absent_even_without_gitleaks" || bad "no config, no gitleaks: $out"
out="$(N fix gitleaks-rules "$r")"
[ "$(st "$out")" = unknown ] && [[ "$(dt "$out")" == "not proved:"* ]] && [ "$(wr "$out")" = '[".gitleaks.toml"]' ] \
  && same_as_house "$r/.gitleaks.toml" && ok "fix_without_gitleaks_writes_and_says_not_proved" || bad "fix, no gitleaks: $out"
out="$(N check gitleaks-rules "$r")"
[ "$(st "$out")" = unknown ] && [[ "$(dt "$out")" == *"gitleaks not found"* ]] \
  && ok "config_present_without_gitleaks_is_unknown" || bad "config, no gitleaks: $out"

echo "== stub gitleaks: house config =="
r="$(mkrepo house)"
out="$(S check gitleaks-rules "$r")"
[ "$(st "$out")" = absent ] && ok "stub_no_config_absent" || bad "stub absent: $out"
out="$(S fix gitleaks-rules "$r")"
[ "$(st "$out")" = fixed ] && [ "$(wr "$out")" = '[".gitleaks.toml"]' ] && same_as_house "$r/.gitleaks.toml" \
  && ok "fix_writes_the_house_config" || bad "fix house: $out"
[ "$(tr -cd '\r' < "$r/.gitleaks.toml" | wc -c | tr -d ' ')" = 0 ] && ok "house_config_written_with_lf" || bad "CRs in written config"
out="$(S check gitleaks-rules "$r")"
d="$(dt "$out")"
[ "$(st "$out")" = present ] && [[ "$d" == *"usr01 (anthropic-any-key)"* ]] && [[ "$d" == *api03* ]] && [[ "$d" == *admin01* ]] \
  && ok "check_proves_every_shape_and_names_its_rule" || bad "check after fix: $out"
grep -q '^stdin ' "$LOGS/gitleaks" && ! grep -qE '^(git|dir) ' "$LOGS/gitleaks" \
  && ok "proof_uses_stdin_never_stages_or_scans_the_tree" || bad "gitleaks argv: $(cat "$LOGS/gitleaks")"
p0="$(git -C "$r" status --porcelain)"; b0="$(bytes "$r/.gitleaks.toml")"
out="$(S fix gitleaks-rules "$r")"
[ "$(st "$out")" = already ] && [ "$(bytes "$r/.gitleaks.toml")" = "$b0" ] && [ "$(git -C "$r" status --porcelain)" = "$p0" ] \
  && ok "fix_again_is_already_and_writes_nothing" || bad "fix again: $out"

echo "== stub gitleaks: the user's own config =="
# defaults only: the measured gap (usr01 goes through)
r="$(mkrepo own-defaults)"; printf '%s\n' '[extend]' 'useDefault = true' > "$r/.gitleaks.toml"; b0="$(bytes "$r/.gitleaks.toml")"
out="$(S check gitleaks-rules "$r")"
[ "$(st "$out")" = absent ] && [[ "$(dt "$out")" == *"misses usr01"* ]] && [[ "$(dt "$out")" != *api03* ]] \
  && ok "own_defaults_only_config_misses_exactly_usr01" || bad "own defaults: $out"
out="$(S fix gitleaks-rules "$r")"
[ "$(st "$out")" = failed ] && [[ "$(dt "$out")" == *"never edits"* ]] && [ "$(wr "$out")" = '[]' ] && [ "$(bytes "$r/.gitleaks.toml")" = "$b0" ] \
  && ok "fix_never_edits_the_users_config" || bad "fix own: $out"
# the user's config that already does the job (house text plus their own allowlist)
r="$(mkrepo own-good)"; { tr -d '\r' < "$HOUSE"; printf '%s\n' '' '[allowlist]' "paths = ['''fixtures/''']"; } > "$r/.gitleaks.toml"
git -C "$r" add .gitleaks.toml; git -C "$r" commit -q -m own; b0="$(bytes "$r/.gitleaks.toml")"
out="$(S check gitleaks-rules "$r")"; [ "$(st "$out")" = present ] && ok "own_good_config_present" || bad "own good: $out"
out="$(S fix gitleaks-rules "$r")"
[ "$(st "$out")" = already ] && [ "$(bytes "$r/.gitleaks.toml")" = "$b0" ] && [ "$(wr "$out")" = '[]' ] \
  && ok "own_good_config_fix_already_committed_nothing_to_offer" || bad "own good fix: $out"
# a config gitleaks cannot load: failed, never "misses"
r="$(mkrepo own-broken)"; printf '%s\n' '# STUB-BROKEN' '[extend' > "$r/.gitleaks.toml"; b0="$(bytes "$r/.gitleaks.toml")"
out="$(S check gitleaks-rules "$r")"
[ "$(st "$out")" = failed ] && [[ "$(dt "$out")" == *"could not use"* ]] && ok "unloadable_config_is_failed" || bad "broken: $out"
out="$(S fix gitleaks-rules "$r")"
[ "$(st "$out")" = failed ] && [ "$(bytes "$r/.gitleaks.toml")" = "$b0" ] && ok "unloadable_config_fix_failed_unchanged" || bad "broken fix: $out"
# not a regular file
r="$(mkrepo own-dir)"; mkdir "$r/.gitleaks.toml"
out="$(S check gitleaks-rules "$r")"; [ "$(st "$out")" = failed ] && ok "config_path_that_is_a_directory_is_failed" || bad "dir: $out"
out="$(S fix gitleaks-rules "$r")"; [ "$(st "$out")" = failed ] && [ -d "$r/.gitleaks.toml" ] && ok "fix_leaves_a_directory_alone" || bad "dir fix: $out"

echo "== a path inside the repo =="
r="$(mkrepo sub)"; mkdir -p "$r/a b"
out="$(S fix gitleaks-rules "$r/a b")"
[ "$(st "$out")" = fixed ] && [ -f "$r/.gitleaks.toml" ] && [ ! -e "$r/a b/.gitleaks.toml" ] \
  && ok "subdir_argument_writes_at_the_top" || bad "subdir: $out"

echo "== real gitleaks =="
REALGL="$( . "$SKILL_DIR/lib/common.sh"; . "$SKILL_DIR/lib/secretscan.sh"; _ss_gitleaks )"
if [ -z "$REALGL" ]; then
  for t in real_defaults_miss_usr01 real_house_config_catches_every_shape real_commit_with_usr_key_blocked; do
    echo "  SKIP: $t (gitleaks not found)"
  done
else
  r="$(mkrepo real-defaults)"; printf '%s\n' '[extend]' 'useDefault = true' > "$r/.gitleaks.toml"
  out="$(bash "$RITUAL" check gitleaks-rules "$r")"
  [ "$(st "$out")" = absent ] && [[ "$(dt "$out")" == *"misses usr01"* ]] && [[ "$(dt "$out")" != *api03* ]] \
    && ok "real_defaults_miss_usr01" || bad "real_defaults_miss_usr01: $out"
  r="$(mkrepo real-house)"
  bash "$RITUAL" fix gitleaks-rules "$r" >/dev/null
  out="$(bash "$RITUAL" check gitleaks-rules "$r")"
  [ "$(st "$out")" = present ] && [[ "$(dt "$out")" == *"usr01 (anthropic-any-key)"* ]] \
    && ok "real_house_config_catches_every_shape" || bad "real_house_config_catches_every_shape: $out"
  # the two steps together: the secret-scan block loads the repo's .gitleaks.toml with no flag
  bash "$RITUAL" fix secret-scan "$r" >/dev/null
  git -C "$r" add .gitleaks.toml; git -C "$r" commit -q -m 'gitleaks config'
  h0="$(git -C "$r" rev-parse HEAD)"
  printf 'token = %s\n' "$(awk -F '\t' '$1 == "usr01" { print $2 }' "$TMPROOT/keys.txt")" > "$r/creds.txt"
  git -C "$r" add creds.txt
  err="$(git -C "$r" commit -q -m leak 2>&1)"; rc=$?
  [ "$rc" != 0 ] && [ "$(git -C "$r" rev-parse HEAD)" = "$h0" ] && [[ "$err" == *anthropic-any-key* ]] \
    && ok "real_commit_with_usr_key_blocked" || bad "real_commit_with_usr_key_blocked: rc=$rc $err"
fi

finish
