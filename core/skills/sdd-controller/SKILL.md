---
name: sdd-controller
description: Use when acting as the CONTROLLER in subagent-driven development - writing implementer or reviewer dispatches, judging a subagent's report, deciding whether a task or branch is done, or checking whether a stalled-looking subagent is working. Complements superpowers:subagent-driven-development with the controller discipline this user's projects learned the hard way.
---

# SDD controller discipline

`superpowers:subagent-driven-development` says how to run the loop. This says how to avoid the
failures that kept recurring *in the controller's seat*, measured across several of this user's
projects between 2026-06 and 2026-10.

The organising fact: **the subagents mostly do exactly what they are told, and their reports are
claims, not evidence.** So the two places defects survive are the controller's own text and the
controller's acceptance of a report.

## 1. Your plan is the likeliest defect

Across ten slices of one project, the review layer's best catches were errors in the controller's plan,
spec or dispatch, not in implementer code. A brief is the implementer's entire world; it cannot
detect that its own premise is false.

- **Verify every premise before writing it as an instruction.** "Never background cargo" rested on
  an unchecked memory and stalled three agents. A dispatch saying "passing `:token` is harmless" was
  false (Vue writes fallthrough attrs to the DOM) and steered an implementer into a token leak.
  **A "this is safe" in a dispatch is an unverified claim until checked.**
- **When a reviewer flags something the plan mandated, the PLAN is the defect.** Fix the plan, then
  the code, then say so in the commit. Never let an implementer comply its way into a bug.
- **Check each brief against the code before dispatching it.** Reading load-bearing assumptions
  (column names, fixture names, prices, whether a guard has a test) found 6 plan defects in one
  run before any implementer saw them. Settle documentation questions in the controller.
- **An extracted brief is a FROZEN COPY.** After any upstream correction, re-extract every brief
  already written.
- **Re-read the spec end-to-end after a mid-flight design change**, and sync it to what shipped
  before the final review. Reviewers treat the spec as authoritative.
- **Expect the dominant defect class to be tests that pass but cannot fail.** Running code, a
  mutation or a probe found them; reading never did.
- **Before trusting any RED, prove the runner fails on a test file that cannot load.** GUT 9.7.1
  logs a parse error, skips that file and still exits 0 with "All tests passed". So a RED that
  failed with "class not defined" was a silent skip, and so was a broken test file sitting in CI.
  Make a deliberately broken test file and confirm the suite fails. Add a guard that compares the
  number of scripts the runner ran with the number of test files on disk. (A Godot project,
  2026-10-06.)
- **When a task's output has an external oracle, run it on real data before you close the task.**
  Don't wait for the acceptance task. In one project (2026-10-14), the beads `ready` rule passed 9
  fixture tests and a clean review. Then a throwaway `examples/` binary on the real export gave 53,
  where `bd` itself had reported 49. The 4 extras shared one property, a blocked parent, so the
  PLAN's rule was wrong. The plan had deferred real data to acceptance, six tasks later. Fixtures
  encode the plan's understanding, and only the oracle can disagree with it.
- **A config file that sets a value explicitly pins the old behaviour past a code fix.** In one
  project (2026-10-15), moving the ritual version source from the source clone to the
  installed plugin was correct in code. But the repo's `config/sb.toml` named the clone path
  explicitly, and would have overridden the fix on the one machine that mattered. When a default
  moves, grep every config file for the key, and put deleting the stale line in the brief.
- **A rule change has copies the plan will not name.** On 2026-10-21 a change to how memory keys
  are derived left the old rule in three places: tests' hand-built expected values, a fallback
  branch, and two shipped docs. A red team found the tests and the final review found the docs.
  The same seam runs the other way. Two entries added to a data file broke a test that parses the
  real file, and nobody noticed for a day, because the suite that reads it never ran. Before
  planning a change to a rule or a shared file, grep for its SHAPE (the transform, the file name)
  across tests, fallbacks and docs, and list every hit in the brief.
- **A ruling that makes a step run on EVERY invocation must be costed with the real tool first.**
  Before ruling, ask what the step's check already does. A ruling that ran each fix whenever its
  check said `present` closed a real gap: leftovers from an interrupted run. But the secret-scan
  check already ran a live proof on every run, planting a fake key and running the commit hook.
  So the ruling added a second, identical proof: about 6.9 s and one more fake-key plant per run,
  to catch a rare case. Two scoped reviews passed it. A side agent caught it by asking what the
  change cost the user. The fix was a `--proved` flag that reuses the check's result (2026-10-18).
  "Idempotent" means safe to repeat, not cheap to repeat.
- **A defensive "also reset X" ruling is often an equivalent mutant.** Before ruling it, check
  whether X's only writer always runs before X's only reader. A ruling to clear an "aim broken"
  flag at every grab added a line no test could fail: the swap's start assigned the flag on every
  push, and the line printing it always ran later. The implementer's own mutation found 0 failures
  and it was removed a task later (2026-10-19). The same run's plan also asserted a final position
  that its own coordinates contradicted; compute a plan's geometry from its numbers before writing
  an assertion on it.
- **Run `scripts/sdd-workspace` with the PROJECT as the working directory, never the skill's.** It
  resolves the repo from cwd, so a call made from the skill directory created the workspace inside
  the repo that holds the skill instead of the project (2026-10-19). Check the printed path is under the project.
  **The same holds for `task-brief` and `review-package` in a worktree**, and the Bash tool resets
  cwd to the session's start folder after every call. So the session's main checkout is the
  default, not the worktree. Put `cd <worktree> &&` in the same command as every script call. A
  `task-brief` run without it wrote the brief, and a second workspace, into the main checkout
  (2026-11-04).
- **A doc correction that restates code's branches in prose regresses.** Fixing one false sentence
  about a function's edge cases took four rounds. Each rewrite restated the branches and added a new
  false absolute ("unclamped", "no code bounds it", "only one branch"), and each scoped re-review
  found it. What ended it was a new approach, not a new wording. State the normal case precisely,
  with its scope; point at the function and its named tests for the rest; and allow no "only",
  "never", "nothing" or "unbounded" unless a cited line enforces it. The first false sentence was
  the controller's own plan estimate ("roughly 1.0 to 1.33"), copied into the doc as a guarantee.
  Mark estimates as such where they are born (2026-11-05).
- **A plan that says HOW to measure something under engine timing is a premise; probe it first.**
  A plan offered "real time = scaled `delta` / `Engine.time_scale`" for a camera push-in. In Godot
  4.7.2 the `_process` of the frame in which the scale drops still receives the OLD scale's delta,
  so a 0.3 s push-in was used up on its first frame. All its tests passed because they set the scale
  BEFORE calling `push_in`, an order the game never uses; a reviewer's 20-line probe found it
  (2026-10-20). **A test must reproduce the production call order**, or it tests a different
  program.
- **When the spec states an invariant, the plan carries a property test for it.** A rule the spec
  phrases as "always", "never" or "equals" ("a deck is always valid", "compaction loses nothing")
  is a property. Give each one a task that names the pattern (testing-standards § Property-Based
  Tests) and the project function under test, so the property cannot drift onto a dependency. An
  implementer can special-case an example test; it cannot special-case a property. The task
  reviewer checks two things: the property calls the project's code, and a named mutant failed it.
  (Adopted 2026-12-16 from outside practice; not yet measured in a run here.)
- **A shared-type change and the consumers it breaks are one task.** A plan changed a query type
  from enums to `Option<String>` in Task 5, which deliberately broke the controller, and Tasks 6-8
  rewrote its consumers. Per-task gates compile the whole crate, so no task could pass alone. Run
  them as one dispatch with one workspace gate; a caller missed deep in a worker service surfaced
  only there (2026-06-04).

## 2. What goes in every dispatch

Put the standing items in the shared context file **before the first dispatch**. A rule that was
already written down still caused a park when it lived in a memory instead of the brief.

- **Absolute test counts, never deltas.** "The suite is at 1246 and must be 1251", not "baseline +
  5" — a fresh agent reads "baseline" as its own starting count.
- **A test for EVERY public method and state transition the task adds**, not just the brief's
  examples. Plans write illustrative tests; reviewers then flag the gap and cost a fix round.
- **"Would this test pass against a broken implementation?"** — verbatim, in implementer AND
  reviewer dispatches.
- **Run long commands in the FOREGROUND, with a long timeout.** Implementers that background a
  gate and wait on a Monitor never wake. **Measure the full suite first:** if it outlasts the
  tool's foreground ceiling (the Claude Code Bash tool: 600 s), this instruction cannot be obeyed.
  Then implementers get a targeted gate instead: their task's test files, the neighbours the brief
  names, and lint over the whole tree. The controller runs the full suite itself, in the
  background, with a terminal `REAL_EXIT=$?` line it reads back. (2026-11-22: an 11-minute suite;
  every task ran its targeted gate, and the controller's full runs closed the chain.)
  **Even under the ceiling, "foreground" is not guaranteed.** The harness moves a long foreground
  command to the background when a message arrives, and under memory pressure Claude Code's
  reaper kills idle background shells: one gate died at 91% with 0 failures (2026-12-13). A gate
  with no terminal marker is UNKNOWN: the implementer reports BLOCKED and does not commit. The
  reaper says not to restart on your own, so the controller asks the user, re-runs the gate in
  the foreground, and commits from the implementer's prepared message.
- **Commit from Bash with `git commit -F <file>`**; on Windows see git-standards (the BOM rule). On
  machines with a command guard, `$(...)` in `-m` is denied.
- **Say that committing is the implementer's job; only a push needs the user.** One fix agent
  finished and tested its work, then stopped short of the commit because it believed a commit
  needed the user's approval (2026-10-26).
- **Report rather than resolve** wherever the controller made a non-obvious call, and report any
  disagreement with a pre-registered number rather than reconciling it.
- **Write the full report to a file and return verdict + path.** Long returns truncate. For long
  reviews, require appending each result to the file before starting the next.
- **List every claim you did NOT execute**, then route those to a reviewer told to RUN them.
- **Grep the staged diff for mutation markers** (`and False`, `if False`, `if True`) before every
  commit. A deliberate mutation once sat in the working tree of a security guard.
- **Keep the tracking-issue close out of the implementer's scope.** It belongs after the final
  review.
- **A bead id alone on a commit-body line marks that bead finished** where the repo's beads
  convention reads it that way (the house PRIME does). Per-task commits of a bead that spans the
  whole plan reference it inline (`Refs <id>`); only the commit that closes it puts the id alone on
  a line. A dispatch that put the id on its own line made 15 commits in one stage mark the stage
  bead done while it stayed open (2026-11-22).
- **In a repo with a `NEXT.md` handoff, every implementer and fixer dispatch says: never edit
  `NEXT.md`.** The handoff is written in the main checkout after the merge. The handoff hook only
  warns, and a fix-wave agent edited `NEXT.md` in the worktree anyway, so the controller had to
  revert it in a separate commit (2026-11-10).
- **`scripts/task-brief` copies only the task's own section.** The plan's Global Constraints and
  Review Focus, where the exact values and rows live, are not in it, though the brief refers to
  them. Extract both once into `globals.md` in the workspace and name that file in every implementer
  and reviewer dispatch (2026-10-20: a 24-line brief pointed at constants it did not carry).
- **The gate is CI's exact commands, over the whole tree.** Copy them from the workflow files into
  Global Constraints: lint, type-check (`vue-tsc`, `tsc`) and build as well as tests. A unit run
  does not type-check. Four projects learned it separately; in one, eleven tasks ran only the test
  suite and the branch reached a 36-commit whole-branch review with CI lint red.
- **Pick the narrowest agent type that can do the job.** Read-only fan-out goes to Explore or a
  script, not general-purpose, which can spawn its own children: six general-purpose searchers
  looped 88–125 tool calls each and hit the monthly spend limit (June 2026). Fork only when the
  task needs the whole conversation. A fork inherits the plan and may run all of it: one given a
  scoped task built and committed an entire feature, 56 minutes and 401k tokens.
- **Reviewers on a shared checkout get a GIT DISCIPLINE block at the top of the prompt**: never
  `git checkout`, `switch`, `restore`, `reset` or `stash`; inspect only with `git show <sha>:<path>`
  and `git diff`. A reviewer's `checkout <sha>` then `checkout main` parked the tree on the first
  commit and looked like data loss, twice; a soft "use git diff" line did not stop the second time,
  and the block stopped it across 5+ reviewers. The risky window is a clean tree between commits.
- **Name a scratch directory in every dispatch, and say "write nothing outside it".** Without one,
  subagents improvise: a reviewer backed a file up to `G:/tmp_inv_backup.rs`, an implementer logged to
  `G:\tmp_red.log`, and another left `scratch_check.log` in the main checkout. Their own deletes were
  then refused by the safety check (a delete outside the working tree), so cleanup fell to the user.
  Once dispatches named a session scratch path, no more strays appeared (2026-12-16). Read-only
  reviewers need it too: probe programs are writes. **Naming the directory is not enough; require
  absolute paths for every redirect.** The next plan's dispatches named both the worktree and the
  scratch path, and one implementer still left nine `cargo` logs (`t.log`, `red.log`, ...) and its
  commit-message draft in the MAIN checkout's root: a bare `> t.log` lands in whatever directory
  the shell is in, and the harness can reset that to the main checkout (2026-12-17). Write "every
  `>` and `-F` file is an absolute path under <scratch>", and `git status` the main checkout after
  each task.

## 3. Mutation evidence: demand a count, pre-registered

Asking "did it fail?" invites a yes. Asking **"how many failed, and which?"** audits the tests, and
repeatedly audited the controller too.

- **Name the mutation exactly** (line, from, to), state which test must fail, and write the expected
  count down first. Let implementers pre-register their own; theirs beat the plan's predictions.
- **Count the list, never derive it.** Three predictions in one session lost to mental arithmetic.
- **Assert the mutation anchor matches EXACTLY once**, CRLF included. Otherwise it widens silently
  (one `sed` hit three functions) or never applies (a zero that is really `BROKEN MUTANT`).
- **A mutation must leave the code runnable and must change behaviour.** Breaking a SQL placeholder
  "failed" 22 tests and tested nothing. Rewording a log message tests your phrasing.
- **Read disagreements by direction:**
  - **Overshoot** → suspect the mutant first (crash, wider match), then the test's name.
  - **Undershoot** → suspect the tests; a survivor is often the headline assertion.
  - **Zero** → before calling the test weak, check for a duplicated guard, a lower layer (DB, type
    system) enforcing the same rule, a boundary literal the code has since moved, or inputs on
    which the two constants agree.
- **Run mutations against whole modules.** A `-k` filtered zero is UNKNOWN.
- **A property test that survives a mutant is UNKNOWN after one run.** Its inputs are random, so
  the survival may be luck. Re-run with a raised case count before calling the property weak (see
  testing-standards § Property-Based Tests).
- **When a fix adds a test, recount every pre-registered mutation on the lines it touches.**
- Fail-first where possible: against the broken code before the fix lands.
- **Revert a mutation with a targeted edit, never `git checkout <file>`.** The file usually also
  holds the task's uncommitted work: one implementer's checkout revert wiped two of its own fixes.
  It noticed and redid them, and the scoped re-review then had to prove the commit held them and no
  leftover mutant (2026-10-20). Put this in the dispatch whenever a fix round includes a mutation.
- **A revert from a backup copy leaves the build stale.** Moving back a copy taken before the
  mutation restores an mtime older than the mutated build, so cargo (which fingerprints by mtime)
  silently reused the mutated binary: a `cargo build` with REAL_EXIT=0 had run on a mutated crate,
  and the tell was a "never used" warning only the mutation could cause (2026-10-11). `touch` the
  restored file, or revert with `git show HEAD:<path> > <path>`.

## 4. Verify reports, including the reviewers'

- **Build every review range from `git log`, never from a report's commit list.** A fix-wave
  implementer listed its three commits out of order, and the controller took the "last" one as the
  range head, so the scoped re-review first saw two of the three and missed the fix that mattered.
  Run `git log --oneline <base>..HEAD` before packaging. The same session, an implementer reported
  deleting a stray file it had left in the main checkout; `git status` there showed it was still
  present. Check the main checkout after every task (2026-11-26).
- **Before the merge, run `git ls-files -ci --exclude-standard`.** It lists tracked files that the
  ignore rules cover, which only a force-add can produce. An implementer force-added its report
  from the gitignored SDD workspace into a feature commit; the task review and the whole-branch
  review both passed it, and it surfaced only in the merge's file list (2026-12-04).
- **Check each task's `Co-Authored-By:` trailer with `git log --format=%B`.** Implementers on a
  cheaper model sign commits with their OWN model name, even when the dispatch spells out the
  exact trailer line: seven of a plan's Sonnet-run commits read "Claude Sonnet 5.5" against a
  brief that gave the Opus line verbatim (2026-12-17). A squash merge with the right trailer
  hides it; a plain merge keeps it. Catch it per task and have the implementer amend, or plan
  the squash.
- **Run the suite yourself once, at the end.** Reviewers are told not to re-run it, so every number
  in the chain comes from the implementer it measures. One controller gate closes the chain.
- **An implementer's gate counts as yours only when three facts line up.** Every changed file's
  mtime is earlier than the gate logs' creation time. The tree is clean at the commit. Every log
  carries `REAL_EXIT=0`. Then the gates covered the exact committed tree, and re-running them adds
  nothing; on a 50-minute suite that is real time. If any of the three fails, run them yourself.
  A merge from main is a new tree and always needs a fresh gate. So does a run that stopped
  without its terminal marker: a passing tally up to the kill point is not a pass. A merge can
  also break a test that pins a total, such as a count of registered hooks, when both sides add
  one; only the gate on the merged tree finds that (2026-10-19).
- **A gate on one OS cannot see what that OS cannot represent.** Windows has no Unix file
  permissions, so a test that a hook keeps mode 750 passed there while the code turned it into
  751; only the Linux gate caught it (2026-10-26). When CI skips suites on Linux, run them there
  directly and compare the failing test names against the pre-batch tree run the same way: only
  new names belong to the branch.
- **An equivalence oracle covers only the conditions its cases vary.** A differential of old
  against new code passed 1,040 of 1,040 cases on Windows and Linux, and the final review still
  found two regressions: every case ran in one locale (the one where Git Bash `[[ =~ [A-Za-z] ]]`
  and GNU grep agree) and no fixture held an invalid UTF-8 byte (which makes bash `read` join two
  lines). Before trusting one, list what the old code depended on that the fixtures hold constant
  (locale, byte classes, NUL, CR, tool build, OS) and vary each at least once (2026-10-29).
- **When a gate is too slow, profile the checker before cutting the gate.** A full Windows
  differential was estimated at ~8 h and dropped; the user asked to shorten it instead. 55-85 % of
  each case was the checker fingerprinting files one process per file. Batching that, proved
  byte-identical on 65 cases, halved each case and the full run went back in (2026-10-29).
- **A gate on a `git archive` copy has no history**, so a test that reads git history skips there.
  Pre-register counts from the same kind of tree, or expect the skip: an archive gate read 99
  where the worktree read 100, and the difference was one SKIP line (2026-10-29).
- **A count moving the wrong way is the tell** — "40 tests" right after adding two, when the true
  number was 60.
- **Before a number scores a fix, name the layer the fix lives in** — prompt, parser, merge,
  render — and confirm the probe actually executes that layer. A well-formed, correctly computed
  number can answer an adjacent question: a scorer that read the model's raw reply could not see
  enforcement inside `merge_ledger`. **Verification done inside subagents is invisible from the
  controller's transcript**, so anything that reads only that transcript measures the controller,
  not the work — the 2026-10-05 Tier 2 read found 0 genuine unverified claims in 50 once this was
  accounted for. Tell: a second signal from the same run that the headline cannot explain.
- **A reviewer's suggested fix is a hypothesis.** Twice, applying one verbatim would have introduced
  a bug. The problem is the finding; the cure is a suggestion. A claim about framework behaviour
  needs the framework's source opened.
- **A claim of INDEPENDENCE needs a perturbation control, not a green run.** "The suite no longer
  reads the developer's tuning file" passed 204/204 on the file as it stood, and that run also passes
  if the file is still read and happens to hold compatible values. The implementer listed the
  control as not executed. The controller rewrote the file with extreme values (warp 0, buffer 0,
  every new knob flipped), re-ran, then restored it from git: still 204/204. Only that run measured
  the claim. Whenever a task claims "X no longer depends on Y", change Y and run it. (A Godot
  project, 2026-10-10.)

## 5. Judge progress by artefacts, never liveness

Liveness and progress are independent in both directions: a live agent can have stopped, and a
finished run leaves no process.

- **Pick the artefact the current phase writes:** source and commits while editing, the build/test
  log's mtime while compiling, the report file when finishing. A frozen tree during a 16-minute
  compile is not a stall.
- **"Idle" is not "finished".** Check `git status` too — one agent finished everything except the
  commit, and judging by commits alone would have re-dispatched over a finished sweep.
- **Never run the toolchain while an implementer holds the worktree.** One build directory, one
  lock — a controller "quick check" is contention.
- **Default to dispatching.** True stalls are rare (24/24 and 15/15 completed in measured runs). If
  one hangs, review its diff inline from the base SHA you recorded before dispatch. A subagent that
  died mid-task left its edits in the tree: read the diff, run the gate, dispatch only the rest.

## 6. Shared state is not visible from the file list

- **Disjoint files is not independence.** One project's test DB drops the schema in every fixture; two
  concurrent runs produced 1 failed + 22 errors. Overlap implementers only with READ-ONLY reviewers
  told not to run the suite. If a collision happened, both results are UNKNOWN; re-run one at a time.
- **Agent toolchain runs share USER-level state with the human, not just the repo.** Headless Godot
  test runs write to the same `user://logs` directory as the developer's own play session, and Godot
  keeps five files. Within minutes the log of the developer's hang had been rotated out, and its
  evidence was gone. When the human is playing or testing while implementers run, point agent runs
  at their own log/cache path (Godot: `--log-file <tmp>`), and capture any crash evidence the
  moment it is reported. (A Godot project, 2026-10-10.)
- **A worktree subagent starts from `origin/<default>`, not your local HEAD.** `Agent` with
  `isolation: "worktree"` branched from the last PUSHED commit; local main was 4 commits ahead, so
  the branch lacked them, hit 1 rebase conflict, and code added meanwhile failed 2 of the new lint
  rules. Before merging, bring the branch up to local `main` (rebase, or merge when its commit ids
  are cited: next bullet) and re-run lint and tests there; if the
  repo is often unpushed, tell the implementer which commit to start from. (An image-generation pipeline project, 2026-11-04.)
- **When the branch's record cites its commit ids, integrate with a merge commit, never a rebase or
  squash.** A close-out listed 28 branch commits by id (rulings, mutation evidence, review fixes); a
  rebase or squash onto `main` would have rewritten every one, leaving the durable record pointing at
  commits that no longer exist. Merge with `--no-ff`, then run the full gate on the merge commit,
  which is a new tree. Rebase only a branch whose ids nothing outside git records. (A web app
  project, 2026-11-24.)
- **After any task touching global nav, routing or always-mounted UI, run the FULL suite.** A
  wizard's global guard regressed ~16 e2e specs that per-task runs could not see.

## 7. The final whole-branch review earns its cost

Per-task review structurally cannot see cross-task seams: a number produced in three tasks and read
by none; two independently written predicates that drifted; a value re-resolved across a function
six tasks edited. Dispatch the final review on the most capable model, point it at cross-task
coherence explicitly, and give every reviewer **named risks, each with one focused check** — nearly
every Important finding in one run came from a named risk.

- **When a fix round is split across implementers, give every finding one named owner** ("I4 is
  Fix B's item 9"). Findings were split into a code fix and a docs fix; the code brief called I4
  "being corrected separately" and the docs brief never mentioned it, so it was the one finding of
  20 left unfixed (2026-08-14). The same applies to a plan step that promises a correction: check
  that the step's text actually contains it.

- **Name "every preview of an outcome against the action that produces it" as a final-review risk.**
  A debug indicator drew where a grab's swap would leave the target, computed from the player's
  position before the press; the grab warps first, so at range the line was up to 2 m off. Its
  test compared the drawn line with the same pre-warp formula, a symmetric control, and the
  per-task review approved it. The final review caught it (2026-10-19). Fix shape: one helper that
  both the action and the preview call, tested against a hand-computed value in a setup where the
  action changes the inputs.

- **Before pushing to a public repo, scan the commit messages and the WHOLE tree, not only the
  diff.** Per-task privacy scans read only the code changes. The branch's own messages, written
  mid-task, carry project names and paths just as easily. Files that were already on main were
  never in any diff at all: a full-tree scan before one release found 98 lines naming private
  projects, all older than the branch. Scan term by term, with a planted control (2026-10-19).

## Provenance

Promoted 2026-10-05 from eight private project memories in five projects; the detail and dated
evidence stay there.
