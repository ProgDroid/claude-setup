#!/usr/bin/env bash
# Tests for hydrate-memory.sh.
#
# Run:  bash personal/hooks/test-hydrate-memory.sh
# HOME is redirected to a temp dir so the real memory corpus is never touched.

set -uo pipefail

# Each case supplies its own gate; the ambient environment must never supply
# it. This script is itself run inside cloud sessions, where the environment
# exports CLAUDE_CLOUD_SESSION=1 -- inheriting it makes the gate-unset cases
# fail against a hook that is behaving correctly. (2026-09-15)
unset CLAUDE_CLOUD_SESSION

HOOK="$(cd "$(dirname "$0")" && pwd)/hydrate-memory.sh"
# Expected keys come from the hook's own memory_key, never a re-derivation: on Git Bash it
# rewrites a /c/... path to C:/... first (C--Users-...), which `tr` alone does not, so every case
# whose temp dir sat on a drive path looked under a key the hook never wrote (sb 20261201-c4fa).
# The rule itself is pinned by case 4 and by the sync-memory tests.
. "$(dirname "$HOOK")/lib-memory.sh" || { echo "cannot source lib-memory.sh"; exit 1; }
pass=0
fail=0

ok()   { echo "  PASS: $1"; pass=$((pass + 1)); }
bad()  { echo "  FAIL: $1"; fail=$((fail + 1)); }

# Creates a fake repo with committed memories, and an isolated fake HOME.
# Echoes the memory destination the hook should populate.
setup() {
  repo="$(mktemp -d)"
  fakehome="$(mktemp -d)"
  mkdir -p "$repo/.claude/memory"
  echo "- [Thing](thing.md) - a hook" > "$repo/.claude/memory/MEMORY.md"
  printf -- '---\nname: thing\n---\nbody\n' > "$repo/.claude/memory/thing.md"
  cd "$repo" || exit 1
  # Claude Code's rule: every character outside [A-Za-z0-9] becomes '-' (a mktemp dot included).
  key="$(memory_key "$PWD")"
  dest="$fakehome/.claude/projects/$key/memory"
}

echo "== hydrate-memory.sh =="

# 1. Gate set: repo memories land in the subsystem's path
setup
HOME="$fakehome" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" >/dev/null 2>&1
if [ -f "$dest/thing.md" ] && [ -f "$dest/MEMORY.md" ]; then
  ok "copies repo memories into ~/.claude/projects/<key>/memory/"
else
  bad "copies repo memories into ~/.claude/projects/<key>/memory/ (dest=$dest)"
fi

# 2. Gate unset: must not touch anything
setup
HOME="$fakehome" bash "$HOOK" >/dev/null 2>&1
if [ -e "$dest/thing.md" ]; then
  bad "does nothing when CLAUDE_CLOUD_SESSION is unset"
else
  ok "does nothing when CLAUDE_CLOUD_SESSION is unset"
fi

# 3. Repo has no .claude/memory: exit 0, no crash
repo="$(mktemp -d)"; fakehome="$(mktemp -d)"; cd "$repo" || exit 1
HOME="$fakehome" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" >/dev/null 2>&1
[ $? -eq 0 ] && ok "exits 0 when the repo carries no memories" \
             || bad "non-zero exit when the repo carries no memories"

# 4. Project key derivation matches the verified cloud format
got="$(printf '%s' "/home/user/repo" | tr '/' '-')"
[ "$got" = "-home-user-repo" ] \
  && ok "key derivation: /home/user/repo -> -home-user-repo" \
  || bad "key derivation produced '$got', expected '-home-user-repo'"

# 5. Existing unrelated memories in the destination survive
setup
mkdir -p "$dest"
echo "keep me" > "$dest/pre-existing.md"
HOME="$fakehome" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" >/dev/null 2>&1
if [ -f "$dest/pre-existing.md" ] && [ -f "$dest/thing.md" ]; then
  ok "merges rather than replacing the destination directory"
else
  bad "merges rather than replacing the destination directory"
fi

# 6. Plugin memories are loaded too, and a repo memory of the same name wins
setup
plug="$(mktemp -d)"
mkdir -p "$plug/memory"
printf -- '---\nname: crossproj\n---\ncross-project body\n' > "$plug/memory/crossproj.md"
printf -- '---\nname: thing\n---\nPLUGIN VERSION\n' > "$plug/memory/thing.md"
HOME="$fakehome" CLAUDE_PLUGIN_ROOT="$plug" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" >/dev/null 2>&1
if [ -f "$dest/crossproj.md" ]; then
  ok "loads cross-project memories shipped with the plugin"
else
  bad "loads cross-project memories shipped with the plugin"
fi
if grep -q 'PLUGIN VERSION' "$dest/thing.md" 2>/dev/null; then
  bad "repo memory must override a plugin memory of the same name"
else
  ok "repo memory overrides a plugin memory of the same name"
fi

# 7. The index is PRINTED, not merely copied. This is the regression that
#    matters most: a cloud session reported "Loaded 13 memories" and had none
#    of them in context, because copying files is invisible to a session whose
#    memory index was already read.
setup
out="$(HOME="$fakehome" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" 2>/dev/null)"
if printf '%s' "$out" | grep -q 'a hook'; then
  ok "prints the repo memory index to stdout (session context)"
else
  bad "prints the repo memory index to stdout (session context)"
fi

# 8. Bodies are NOT printed - index only, so startup cost stays bounded
setup
printf -- '---\nname: big\n---\nUNIQUEBODYMARKER\n' > "$repo/.claude/memory/big.md"
out="$(HOME="$fakehome" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" 2>/dev/null)"
if printf '%s' "$out" | grep -q 'UNIQUEBODYMARKER'; then
  bad "must print the index only, never memory bodies"
else
  ok "prints the index only, never memory bodies"
fi

# 9. Silent when the gate is unset (no stray output in local sessions)
setup
out="$(HOME="$fakehome" bash "$HOOK" 2>/dev/null)"
[ -z "$out" ] && ok "prints nothing when the gate is unset" \
              || bad "printed output with the gate unset: $out"

# 10. Hydration records a sync baseline for what it loaded.
#
# sync_memory_to_repo overwrites a repo file only when that file is still
# byte-identical to something the sync itself previously wrote. A cloud VM
# starts with no such record, so without seeding here EVERY memory a session
# edits looks like an independent divergence at Stop and is refused --
# silently disabling cloud memory write-back, the whole reason these hooks
# exist. Nearly shipped that way on 2026-09-22.
setup
HOME="$fakehome" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" >/dev/null 2>&1
mf="$fakehome/.claude/projects/$key/.memory-sync-manifest"
if [ -s "$mf" ] && grep -q 'thing\.md' "$mf"; then
  ok "records a sync baseline for the memories it loaded"
else
  bad "no sync baseline written (manifest=$mf)"
fi

# 11. THE ROUND TRIP, end to end: hydrate -> the session edits a memory ->
# sync writes it back. This is the capability case 10 protects, asserted
# against both hooks together rather than inferred from a manifest existing.
#
# The repo is initialised BEFORE hydration, as it is in reality -- a cloud
# session always starts from a clone. That ordering matters: both hooks key the
# project off `git rev-parse --show-toplevel`, and on Windows that is a
# different string from $PWD entirely (C:/Users/.../Temp/x vs /tmp/x). Running
# hydrate outside a repo and sync inside one keys the same project two ways,
# which is precisely how the first draft of this test failed.
setup
( cd "$repo" && git init -q -b main 2>/dev/null \
  && git config user.email t@e.com && git config user.name T )
. "$(dirname "$HOOK")/lib-memory.sh" 2>/dev/null
gkey="$(cd "$repo" && memory_key "$(git rev-parse --show-toplevel 2>/dev/null)")"
gdest="$fakehome/.claude/projects/$gkey/memory"
( cd "$repo" && HOME="$fakehome" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" >/dev/null 2>&1 )
printf -- '---\nname: thing\n---\nlearned during the session\n' \
  > "$gdest/thing.md"
( cd "$repo" && HOME="$fakehome" bash "$(dirname "$HOOK")/sync-memory.sh" >/dev/null 2>&1 )
grep -q 'learned during the session' "$repo/.claude/memory/thing.md" \
  && ok "round trip: a memory edited after hydration syncs back to the repo" \
  || bad "round trip broken -- the session's edit never reached the repo"

# 12. MULTI-REPO session: cwd is a plain parent dir (cloud: /home/user) holding
#     several repos. Each child repo's memories must hydrate under ITS OWN key --
#     the key auto-commit.sh/sync-memory.sh later derive from that repo's root.
#     Verified missing 2026-10-03: only the parent's key was used, so every
#     repo's memory was invisible all session.
parent="$(mktemp -d)"; fakehome="$(mktemp -d)"
for r in alpha beta_two; do
  mkdir -p "$parent/$r/.claude/memory"
  git -C "$parent/$r" init -q >/dev/null 2>&1
  echo "- [$r note](note.md) - about $r" > "$parent/$r/.claude/memory/MEMORY.md"
  printf -- '---\nname: note\n---\n%s body\n' "$r" > "$parent/$r/.claude/memory/note.md"
done
mkdir -p "$parent/not-a-repo/.claude/memory"
echo "- [stray](stray.md)" > "$parent/not-a-repo/.claude/memory/MEMORY.md"
out="$(cd "$parent" && HOME="$fakehome" CLAUDE_CLOUD_SESSION=1 bash "$HOOK" 2>/dev/null)"
akey="$(memory_key "$parent/alpha")"
bkey="$(memory_key "$parent/beta_two")"
if [ -f "$fakehome/.claude/projects/$akey/memory/note.md" ] \
   && [ -f "$fakehome/.claude/projects/$bkey/memory/note.md" ] \
   && grep -q 'beta_two body' "$fakehome/.claude/projects/$bkey/memory/note.md"; then
  ok "multi-repo: each child repo hydrates under its own key"
else
  bad "multi-repo: child repos not hydrated under their own keys"
fi
[ -f "$fakehome/.claude/projects/$akey/.memory-sync-manifest" ] \
  && ok "multi-repo: each child repo gets a sync baseline" \
  || bad "multi-repo: no sync baseline seeded for a child repo"
if printf '%s' "$out" | grep -q 'alpha note' && printf '%s' "$out" | grep -q 'beta_two note'; then
  ok "multi-repo: every child repo's index is printed"
else
  bad "multi-repo: child indexes not printed"
fi
printf '%s' "$out" | grep -q 'stray' \
  && bad "multi-repo: a non-git child directory was treated as a repo" \
  || ok "multi-repo: non-git child directories are ignored"

echo "-- $pass passed, $fail failed"
[ "$fail" -eq 0 ]
