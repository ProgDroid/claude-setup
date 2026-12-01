#!/usr/bin/env bash
# Step: gitleaks-rules (a .gitleaks.toml at the top of the repo that catches every Anthropic key
# shape, and a proof that it does). Source this file; do not execute it. Needs common.sh and
# secretscan.sh (its gitleaks resolver) sourced first.
#
# Why: gitleaks 8.30.1's default rules catch sk-ant-api03- and sk-ant-admin01- keys but not the
# sk-ant-usr01- shape (106 characters), measured 2026-10-17 and again 2026-12-01. gitleaks loads a
# .gitleaks.toml at the top of the repository on its own (measured: `gitleaks git --pre-commit
# --staged` with no --config picked it up, untracked), so secret-scan's hook block needs no change:
# this step only puts the house config there (house/gitleaks.toml: the defaults plus
# anthropic-any-key) and proves it.
#
# The proof scans one fake key per shape, each on its own `gitleaks stdin` run with the repo's
# config, and names the RuleID(s) that fired for each. It never counts leaks across shapes (two
# leaks from three keys looks like success), never stages anything and never scans the tree.
# A .gitleaks.toml the ritual did not write is never edited: fix reports what it misses.

_GR_CFG='.gitleaks.toml'
_GR_HOUSE="$RITUAL_SKILL_DIR/house/gitleaks.toml"
_GR_SHAPES=(api03 admin01 usr01)

# _gr_keys -> one "<shape>\t<fake key>" line per shape. Assembled at runtime from hashes, so no
# contiguous key ever sits in this repo (test no_contiguous_anthropic_key_in_source). Bodies are
# 93 characters; api03 and admin01 end in AA as the real ones (and the default rules) do, so those
# are 108 characters; usr01 is 106, the shape the defaults miss.
_gr_keys() {
  local body s
  body="$(printf 'ritual gitleaks-rules proof 1' | sha256sum | cut -c1-64)$(printf 'ritual gitleaks-rules proof 2' | sha256sum | cut -c1-29)"
  for s in "${_GR_SHAPES[@]}"; do
    case "$s" in
      usr01) printf '%s\t%s\n' "$s" "sk-""ant-$s-$body" ;;
      *)     printf '%s\t%s\n' "$s" "sk-""ant-$s-${body}AA" ;;
    esac
  done
}

# check gitleaks-rules <repo>: present = PROVED: the repo's .gitleaks.toml catches every shape.
# absent = no .gitleaks.toml (known without gitleaks), or one that misses a shape (named).
# unknown = a config is there but no gitleaks to prove it. failed = the path is not a regular file,
# or gitleaks could not use the config (it exited non-zero without a "leaks found:" line).
check_gitleaks_rules() {
  local repo="$1" top gl shape key out rc ids caught=() missed=() tail
  top="$(git -C "$repo" rev-parse --show-toplevel)" || die "cannot resolve repo root: $repo"
  top="${top%$'\r'}"
  if [ -e "$top/$_GR_CFG" ] && [ ! -f "$top/$_GR_CFG" ]; then
    emit gitleaks-rules failed "$_GR_CFG at the top of the repo is not a regular file; fix it by hand"; return 0
  fi
  if [ ! -e "$top/$_GR_CFG" ]; then
    emit gitleaks-rules absent "no $_GR_CFG at the top of the repo: gitleaks runs on its default rules, which miss sk-ant-usr keys"; return 0
  fi
  gl="$(_ss_gitleaks)"
  if [ -z "$gl" ]; then
    emit gitleaks-rules unknown "gitleaks not found (PATH, or LOCALAPPDATA/Microsoft/WinGet/Links); cannot prove $_GR_CFG catches every Anthropic key shape"; return 0
  fi
  while IFS=$'\t' read -r shape key; do
    # relative --config from the top: no drive-path conversion for a native gitleaks.exe
    out="$(cd "$top" && printf 'token = %s\n' "$key" | "$gl" stdin --config "$_GR_CFG" --no-banner --no-color --redact --verbose 2>&1)"; rc=$?
    if [ "$rc" -eq 0 ]; then missed+=("$shape"); continue; fi
    if ! grep -q 'leaks found:' <<<"$out"; then
      tail="$(_ss_tail "$out")"
      emit gitleaks-rules failed "gitleaks could not use $_GR_CFG (exit $rc)${tail:+: $tail}"; return 0
    fi
    ids="$(tr -d '\r' <<<"$out" | sed -n 's/^[[:space:]]*RuleID:[[:space:]]*//p' | LC_ALL=C sort -u | paste -sd'+' -)"
    caught+=("$shape (${ids:-rule not named})")
  done < <(_gr_keys)
  if [ "${#missed[@]}" -eq 0 ]; then
    emit gitleaks-rules present "proved: $_GR_CFG catches $(join_by ', ' "${caught[@]}")"
  else
    emit gitleaks-rules absent "the repo's $_GR_CFG misses ${missed[*]}: add the anthropic-any-key rule from the project-start skill's house/gitleaks.toml, and keep [extend] useDefault = true; the ritual never edits an existing $_GR_CFG"
  fi
}

# fix gitleaks-rules <repo>: with no .gitleaks.toml, write the house config (LF, CRs stripped) and
# prove it: fixed, or unknown "not proved: ..." / failed with the file in wrote either way. With one
# already there, nothing is written: already when the proof passes, otherwise failed (or unknown)
# with the check's detail.
fix_gitleaks_rules() {
  local repo="$1" top tmp res st dt
  top="$(git -C "$repo" rev-parse --show-toplevel)" || die "cannot resolve repo root: $repo"
  top="${top%$'\r'}"
  if [ -e "$top/$_GR_CFG" ] || [ -L "$top/$_GR_CFG" ]; then
    res="$(check_gitleaks_rules "$top")"
    st="$(jq -r .status <<<"$res" | tr -d '\r')"; dt="$(jq -r .detail <<<"$res" | tr -d '\r')"
    case "$st" in
      present) emit_already gitleaks-rules "$top" "$dt" "$_GR_CFG" ;;
      unknown) emit gitleaks-rules unknown "not proved: $dt" ;;
      *)       emit gitleaks-rules failed "$dt" ;;
    esac
    return 0
  fi
  tmp="$(mktemp "$top/.ritual-gitleaks.XXXXXX")" || { emit gitleaks-rules failed "cannot write in $top"; return 0; }
  if ! tr -d '\r' < "$_GR_HOUSE" > "$tmp" || ! mv -f -- "$tmp" "$top/$_GR_CFG"; then
    rm -f -- "$tmp"; emit gitleaks-rules failed "cannot write $top/$_GR_CFG"; return 0
  fi
  res="$(check_gitleaks_rules "$top")"
  st="$(jq -r .status <<<"$res" | tr -d '\r')"; dt="$(jq -r .detail <<<"$res" | tr -d '\r')"
  case "$st" in
    present) emit gitleaks-rules fixed "wrote $_GR_CFG (default rules plus anthropic-any-key); $dt" "$_GR_CFG" ;;
    unknown) emit gitleaks-rules unknown "not proved: $dt; wrote $_GR_CFG" "$_GR_CFG" ;;
    *)       emit gitleaks-rules failed "wrote $_GR_CFG, but $dt" "$_GR_CFG" ;;
  esac
}
