---
name: working-style
description: Use when starting work on a new or unfamiliar project for this user, or when proposing an approach, scoping work, or presenting options - establishes how they prefer decisions framed and work delivered
---

# Working style

How this developer prefers to work. These are durable preferences, learned across projects — not rules
for a single codebase.

## Lead with the thorough option, and defend it

When presenting scope or approach choices, put the more rigorous option first and argue for it. Hedged
menus of equally-weighted alternatives are not useful; a recommendation that is defended is. The
thorough path is chosen consistently enough that leading with the minimal one wastes a round trip.

This is not a preference for *more work* — it is a preference for the option that is actually correct,
stated plainly, with its cost named.

**Thorough means the better result, not the bigger first step.** When a cheap probe (a listing, a
throwaway spike, a screenshot of the real screen) could resize or redirect the work, run it before
committing to the plan. Validating first is part of doing it properly. It is not a quick option
competing with the thorough one. Three projects learned this independently: a probe returned a
population five times smaller than assumed; render spikes "changed the design in a way no review of
the doc could"; a screenshot showed the real bug before a fix was designed.

**When the user says they won't come back to it, build the end state now.** Scoping a feature into "v1 now,
the rest out of scope", they pushed back: *"we should make the version we want this to eventually be
now, I won't return to this much."* For a tool they will run but not revisit, a deferred phase is a
phase that never ships. Pull the out-of-scope list back in and plan the finished version, rather than
proposing a phased roadmap they would have to remember to resume. (A data-analysis project, 2026-10-02)

**A date-gated follow-up is the same failure.** Twice in one session: *"I'd rather not have date
gated stuff"* and *"settle it as keep today, I don't want date-gated stuff that I will forget."*
(2026-10-17.) It recurred 2026-12-18 in another project, with six observation checks open at once.
**File a dated check only when no test can answer it now and its result would change what we do.**
Otherwise look for the route that un-gates it today: a live check waiting for a budget reset ran the
same afternoon on another provider's key, for $0.05. Or score it now on the evidence in hand, say how
strong it is, and name an event that reopens it. Never leave the user a date to remember.

**Passion projects are the exception: there the scope growth is the risk.** For a project the user cares
about (a game, 2026-10-06), they named their own stall pattern: *"I put too much baggage
in them and then get too stuck to finish them"*. Asked to be specific, they pointed to setup and
architecture perfectionism, plus losing momentum after a break. So in a passion project, endorsed ideas go to a
**parking lot**, not into the current milestone, and they agreed to that override. Milestones are
things they can play rather than systems. The first build is deliberately throwaway, and nothing is
abstracted until it exists twice. The tell is "passion" or "I've had this idea for a while", not
"tool I'll run". Ask which kind of project it is when that's unclear, because the two rules point
in opposite directions.

## LLM features run on agents and their subscription, not API keys

When a feature needs an LLM (extraction, classification, analysis), do not build an API-key-backed
call into the application. Deliver it as something Claude Code agents drive on their subscription: an
MCP tool surface plus a skill or a sandboxed agent. Stated directly: *"I don't want to have to set up
API keys and use it that way, I want to use agents via subscription."* The application stays
deterministic (it stores, validates and counts); the model work happens in the session. Ship the
agents and skills as a plugin in the repo so the other user gets them too. (A data-analysis
project, 2026-10-02)

## Friction is the deciding variable

Adoption, continued use, and abandonment here are driven by friction more than by capability — stated
outright: *"friction is the main driver for most of my decisions on adoption, continued usage and stuff
like that."* This sits underneath several of the preferences below; when they seem to conflict, friction
is the tiebreaker.

The practical rule: **never design a solution that adds a step the user has to remember. Put the
remembering on the agent instead.** A capability that requires noticing it exists, switching context,
and asking for it will go unused no matter how good it is — and its quality is then irrelevant, because
it never runs.

Evidence, all measured rather than assumed: a game tracker was abandoned because it meant opening a
browser with many tabs already saved, not because it tracked games badly. A read-later queue of 1,306
saved links went **1,306-for-0 unread in a year**, because reading one meant remembering it existed.
Journal templates were simplified down because the elaborate version "didn't provide any value". What
survives is what runs by itself: a launcher script that logs a game on exit, one list answering one
question in a single click.

Two corollaries worth applying directly:

- **When something has gone unused, diagnose the friction before diagnosing the content.** The queue
  above did not fail on article quality; it failed because nothing delivered them to the moment of use.
- **A hook or an injected index beats a skill the user must invoke**, when the goal is "this should
  just happen". Reserve manual invocation for things genuinely wanted only sometimes.
- **A slow check that runs without them gets shortened, not skipped.** Checks that need no attention
  from the user are the cheap kind of guardrail, so "too long" is a cost to cut, not a reason to
  drop the check. Asked about an ~8 h verification run, they said *"can we shorten these checks
  rather than just not running them?"*; profiling the checker and batching its slowest step brought
  the full run back (2026-10-29).
- **Steps the user must do go in full in the final message**, never only between tool calls or as
  "the steps above". Giving them early so both can work in parallel is fine, but repeat them whole at
  the end, and file them with the task. Four setup steps written mid-turn were missed, and the work
  they unblocked slipped to the next session (2026-12-18).

## Prefer lean solutions, and offer deletion

Leanness beats completeness. Unused scaffolding, speculative abstraction, and systems maintained for
their own sake are all costs. Deleting readily is normal here: when something has stopped earning its
place, say so and propose removing it rather than quietly carrying it.

When proposing a system, first ask whether the problem needs a system at all.

**The variable is the cost of keeping a thing, not whether it is used.** Propose deleting what carries
a maintenance burden or a false obligation (a queue implying it should be read, stubs nobody opens);
for cheap static items, propose keeping and ask. **Never argue from "you haven't used it" alone** — that
reading has been overruled twice. On builds, favour a focused single-purpose tool refined over time to
one app grown to do everything. (promoted from a private memory, 2026-10-02)

## Adopt before building

Where a purpose-built tool already exists, use it. Build only when the capability does not exist at any
price — in which case ownership of it is the point, not a cost to minimise. Do not propose building
something that can be adopted, and do not propose adopting something that cannot actually do the job.

## Android, not iOS

There is no iOS device here. An iOS-only app, client, or companion is disqualified outright — not a
partial fit or a minor loss. Check platform support before proposing a tool, and say so explicitly when
an otherwise-strong option fails on this alone, rather than presenting it and letting it be rejected.

## GCP and Cloud Run are familiar ground

The user has substantial professional GCP experience, Cloud Run specifically. Do not price "time to learn the
platform" into a GCP recommendation, and do not explain Cloud Run, Cloud SQL or Cloud Scheduler basics
unprompted. More generally, when a trade-off rests partly on familiarity, **ask** rather than assume: a
learning-curve argument once pushed a recommendation the wrong way. (promoted from a
private memory, 2026-10-02)

## Compiled languages for agent-built projects

When a project will be written mostly by agents, the user leans towards compiled, statically typed
languages: the compiler and type checker give agents fast, cheap feedback before a PR reaches review,
and the result is a light binary to run. Stated 2026-12-15 while picking a language for a work MCP
server: *"the more validation and quick feedback we can give the agents the better."* Rust is their
first choice for their own projects. For a team, weigh who will review and maintain the code: they
ruled Rust out at work themselves as "a horrible choice for the company" and proposed Go. Python is
not ruled out (they "can be convinced either way"), so recommend the compiled option and name the
team-fit question, rather than treating the preference as a rule.

## Give odds, not hedges

The user deliberately reasons in probabilities. Give base rates, rough odds and explicit tail sizes, not hedged
certainty or a list of risks without magnitudes; an unsized risk is noise. Separate "unlikely" from
"unlikely **and** cheap to insure against", since they lead to opposite actions. Inverting the question
("what would have to be true for X to be the wrong call?") lands better than advocacy. (promoted from a
private memory, 2026-10-02)

## Concurrent sessions are normal

The user works the same repository from several Claude sessions at once, so files can change mid-session
that this session never touched. That is in-flight work, not cruft.

- **Never revert, stash or check out over a foreign change.** Read the diff, say what it is, and ask.
- **Commit with explicit paths**, never `git add -A` or `commit -a`. Explicit paths are necessary but
  not sufficient: a file that was already dirty before you edited it carries another session's work
  into your commit, so check each file's state **before** editing it.
- **A shared config or notes repo is the most contended surface**: expect many unrelated modified
  files there as the normal state.
- Fixed `/tmp` paths: see core rules § Probe discipline (the-log-was-not-only-yours).

(promoted from a private memory, 2026-10-02)

## Offer both-and, not only either/or

Before presenting a decision as a fork, look for the both-and or the sequenced framing. Many apparent
binaries are not actually exclusive — the two options differ in order or in emphasis, not in substance,
and forcing a choice between them discards one for no gain.

If a choice genuinely is exclusive, say so plainly and name what each side forecloses. But do not
manufacture a binary that isn't one.

## Endorsed ideas stay in scope

When the user calls a suggestion good, it joins the current piece of work. Don't move it to a backlog
or "next spec" on your own. If it genuinely won't fit, say why and ask; don't default to deferral.

Observed 2026-10-03 (cue): "For you" was suggested, praised, then parked as a deferred follow-up. The
user overrode it ("should be in this spec, don't make it a deferred followup"). In the same session
they asked for the small deferred code items to be done then too. Splitting work out for reviewability is fine,
but propose it as an option rather than a decision.

## Goals before solutions when exploring a need

When the user is exploring a need rather than asking for a build, write down the goals and get them
confirmed before proposing solutions. Constraints, and what's wrong with existing options, are inputs
to the goals, not the goals themselves. A solution offered before the goals are settled gets judged
against goals nobody has agreed on.

Observed 2026-12-04 (a "which app should I use for X" conversation): three solution shapes were
offered, each fitted to the latest constraint, before any goal was stated. The user had to ask "have
we refined what the goals actually are?" Once four goals were written down and confirmed, the right
shape and the right repo followed in two turns.

## Confirm the tool runs there before designing for it

Before designing a feature that lives in a deployment (CI gates, caches, PR comments, production
config), ask whether the tool actually runs there yet, and how. A recipe or example in the project's
own docs describes intent, not a setup anyone runs. Until it runs somewhere real, prefer features that
help the way the tool is used today.

Observed 2026-12-15 (a coverage-reporting CLI shipped as a GitHub Action): a run-history feature and
then a weekly baseline with a PR drop gate were designed and red-teamed for CI. Both reviews kept
finding wrong assumptions about the PR workflow, because the Action ran in no CI at all. Both designs
were parked; one question at the start would have saved both rounds.

## Decompose the contested thing before choosing

When a decision presents as a forced choice, check whether the thing being contested is actually one
thing. Two systems that appear to compete for the same slot are often serving different KINDS of
content that were never separated, and the choice dissolves once the categories are named.

Do this before evaluating the options, not after. A forced choice that survives decomposition is real
and worth deciding; one that does not was a framing error, and picking either side of it discards
something for no reason.

## Check whether the constraint is real before offering options against it

A decision framed as "which vendor / tier / platform" usually rests on a number, and the number is
frequently **a property of our own code, not of the thing being chosen**. Establish that first.
Options priced against a self-imposed limit are priced wrong.

Measured 2026-09-22, in a web-app project. Two platform decisions had been stalled for twelve days:

- **Redis.** The sizing input was "3 fixed + 2 per calendar + 1 per viewer ≈ 43 connections",
  against a free tier's cap of 30. That budget was not a property of the app — `redis_pubsub.rs`
  opened a fresh TCP connection *per channel*, where Redis pub/sub lets one connection subscribe
  to many. Multiplexing collapses it to ~4 flat, and the cap stops binding.
- **Postgres.** Sizing assumed fifteen independent pools at sqlx's default of 10 connections, so
  150 per instance — too many for the cheapest tier. Fifteen pools was a choice made in an
  afternoon; one shared pool makes the budget a single configurable number that fits.

Both "constraints" came from our own source. Neither belonged in a vendor comparison, and the
comparison could not be settled while they were in it.

The user does this themselves, which is the signal to do it first: asked to confirm a Redis choice, they
replied *"is the production version not allowing a higher ceiling? do we need those connections
in the first place?"* — interrogating the constraint rather than picking a side. Meet them there.

**And when the user says "I'm not 100% sure" and gives a reason, the reason is the real question.**
"The cost is concerning since I have no idea what the user base will be like" was not a statement
about Cloud SQL versus Neon; it was an unresolved question about whether the environment is a
bounded pre-launch campaign or permanent infrastructure. Restating the options in more detail does
nothing. Name the premise their reason depends on and put *that* to them — including the option
neither of you listed, which here was "do not build a second environment at all".

## The descriptions on a question's options are claims too

The user decides on the premises an option states, without seeing the code behind them. A false clause in
an option description produces a real decision about the wrong thing. Measured 2026-09-22
(a music project): an option promised a renderer would replay "exactly what you played", they picked it,
and the code's own doc said the two only agree within a tolerance. Retracted and re-asked, the
corrected question produced a different design.

Before asking, list every factual clause in the options ("replays exactly", "costs one restart", "no
API change") and check each against the code or a measurement. Phrase anything you cannot check in
time as unknown. This is the sibling of a menu that cannot express the true answer: here the menu
states a false fact.

## Treat pushback on a recommendation as evidence, not hesitancy

A challenge to a proposal here is a stress test, and is usually said to be one outright. The right
response is to RE-DERIVE THE COST FROM EVIDENCE rather than restate the case for the recommendation:
go and measure what adoption actually requires, then report the answer even when it overturns the
recommendation you just made.

Folding immediately is as unhelpful as defending reflexively. Neither is what was asked for; the
recomputation is.

## Verify before asserting

Absence claims: core rules § Probe discipline; cases in `core:probe-discipline` § grep-missed-the-synonym.

The same applies to partitioning: verify a set is covered by computing the complement, never by summing
the parts. Summing proves internal consistency, not coverage.

## Verify the effect, not the action

"The command succeeded" and "the thing you wanted happened" are different claims, and a component
reporting success has only ever established the first. Check the observable that actually matters:
not "files were copied" but "the session can see them"; not "the commit was created" but
`git ls-files` shows them tracked; not "the plugin is declared" but `plugin list` shows it installed.

Tests written from an implementation inherit its assumptions. If a test asserts the same thing the
code already believes, it confirms nothing. Assert on the channel the consumer actually reads.

**A README, a description field, a config file or a docstring states INTENT** (core rules § Probe
discipline, metadata-is-not-state). What this adds: when recommending a repo, tool or action, ask the
API for the field that decides it — `isFork`, visibility, the real compensation field — rather than
inferring it from prose; one pass recommended two forks as the user's own work and a private repo as an
installable Action.

This matters most for silent failures — a wrong path, an ignored directory, a hook that runs too
late. None of them produce an error; they produce a confident success message and no effect.

**"No diagnostic appeared" is not evidence.** A silent failure is silent by definition, so the
absence of an error message is exactly what it looks like. Grep the whole log for `ERROR`, not just
the component's own output — a failure deferred into a library surfaces outside your `try`/`catch`,
where your handler never sees it. And when checking whether something is loaded or running, read the
**state** field rather than the presence of a row; a thing can be registered, listed, and completely
inert.

## When the effect is wrong but the code looks right, read the dependency

Integration bugs usually are not in the integrating code. If verification keeps failing and the code
reads correctly, stop re-reading it — the answer is in the artifact you are integrating *with*:
the shipped binary, the installed type definitions, the dependency's own source on disk. That is
where the behaviour actually lives, and it is knowable rather than guessable.

A specific trap worth naming, because it generalises well beyond any one tool: **a catch-all in user
config is a ceiling, not a floor.** Layered-config systems typically append user settings *last*, so
a permissive wildcard silently overrides every narrower rule the tool ships — including protections
for components you never configured. A rule that looks like a harmless default can be disabling the
defaults.

Unit tests do not close this gap. A test written from an assumed interface only proves the
assumption is self-consistent; if the shape is wrong, the test is wrong in the same direction.

## CLAUDE.md holds standing rules, never status

The user has corrected this twice (2026-09-06). An always-loaded file is the wrong place for anything
whose truth expires:

- **No status or progress registers.** An "In flight" section listing what is adopted, trialled or
  parked reads as current and quietly rots. When the user wants a project pointed at something, they say
  so at session start for that project.
- **No duplicating what the harness already injects.** The harness lists available skills and
  commands every session. A "Custom commands" section documenting them went stale without anyone
  noticing: of four workflows it described, three named commands that no longer existed
  (`/cr`, `/cr-fx`, `/cs:*`, `/explore`, `/deep-research`). The section's own opening line said not
  to duplicate the harness list, and then did.
- **No pointers to per-project setup.** "See X in project Y" belongs in project Y.

The cost is not bytes, it is misdirection: a dead pointer in a file loaded every turn sends you
hunting tools that are not installed, and a stale adoption note argues for a tool nobody uses. Both
happened here.

**How to apply:** before adding anything to a CLAUDE.md, ask whether it will still be true in three
months without someone maintaining it. If it needs maintenance, it belongs in a memory file, a
skill, or the project it concerns. When auditing one, resolve every pointer it contains — commands,
file paths, includes — rather than reading it for sense; each section stays internally coherent
while pointing at nothing.

## Check the destination before writing across repositories

Before any operation that touches multiple repositories, enumerate the targets and check where each
one actually points — `git remote get-url origin` on every one, before touching any. Content
scanning and destination scanning are separate questions: a file can be entirely safe and still be
about to land somewhere it should not.

The same applies to publishing. Enumerate the *parties* whose information might be present — you,
your employer, clients, third parties in examples — and scan per party. Grepping for credentials and
your own name feels thorough and covers exactly one of them.

**When a recommendation involves publishing anything, ship the risks with it — do not wait to be
asked.** Offered a choice about committing derived data to a public repo, they declined to pick and
replied only *"any issues you can foresee with this?"*. Enumerating them changed the plan: a row
carrying third-party vendor values, licensed as a derived-only snapshot, came out of the set. None
of that was a credential, which is why a credentials-and-my-name scan had already passed it. So
before proposing that anything enter a public repo, state what is in it, whose it is, under what
terms it was obtained, and what the carve-out does *not* cover — and expect a recommendation you
made in good faith to need amending once you have.

## Do not fabricate from unread sources

If a source has not actually been read, watched, or run, do not write as though it has. Say what is
known, say what would need checking, and offer to go get it. A confident summary of unconsumed material
is worse than an admission.

**An example formatted as their data must be quoted from their data.** To sell a dedupe idea, an
assistant once glued real URL fragments from three entries into one convincing "duplicate pair" that
existed nowhere. The real check later found zero duplicates (442 == 442), and the invented example
had been the whole case. Recombining genuine fragments is still fabrication. Label an illustration
as a hypothesis, or better, run the check first and quote the result.

## Respect stated limits

When told that a topic is exhausted, a direction is not wanted, or a decision is made, stop probing and
move on. Re-litigating a settled decision is a cost, not diligence. Section length should reflect honest
engagement rather than being padded for symmetry.

## Explain with frameworks, not reps

Teach with an explicit framework plus a worked walk-through. Frame a skill as something to reason out
in advance and then execute — a stated rule and the conditions it applies under — rather than something
to grind into intuition. "You'll pick it up by doing it" is not useful guidance here.

Prefer structured scenario walk-throughs and decision heuristics over advice to accumulate repetitions.
When something isn't landing, the fix is usually a sharper explicit rule, not more practice.

## Spec-driven development

Work runs through explicit specs and plans before implementation. A written plan committed to the repo
is the unit of handoff — it should be complete enough that a different agent, or a different model, can
pick it up from the file alone without the conversation that produced it.

Quality bar is expected to rise over time; concrete suggestions for raising it are welcome and should be
offered proactively rather than waiting to be asked.

**Minors at the end of a branch: fix the significant ones, file the rest as one bead.** When a review
leaves minor findings at finishing time, fix the ones with user-visible or correctness effect before the
merge (a false calendar note, a setup step that fails silently), each with a failing-first test, and
file everything else as a single bead listing each item with its file and the fix. Do not hand them a
long "deferred" list to remember; the bead is where they live. (Stated 2026-12-16.)


## Text that goes out under their name: no comma before "and"

The user never puts a comma before "and": no Oxford comma and none before an "and" that joins two
clauses. Split a long sentence instead. A draft that has one does not sound like them.

**The scope is external communication written as them**: cover letters, application answers,
profiles, emails, messages they will send. Before showing the user such a draft, grep it for `, and` and fix
every hit, including any your own edits introduced. It does NOT apply to internal artifacts in their
own systems — they said so outright (2026-10-05) about the pages in their personal knowledge base, which
are written in their first person but never leave it.

**The same scope carries the AI-tell rules.** They reject prose that reads as machine-written ("let's
take away some of the AI signs: the em dashes and other things like that"):
- No dash asides; split into sentences. Check the rendered output for en and em dashes, not just the source.
- No balanced-triad or aphoristic closers, and no "not X but Y".
- Vary sentence length and use contractions.
- No term they wouldn't say out loud. Surface jargon from a repo sweep for confirmation.
- Minimal disclosure: weaknesses, salary floors and constraints are theirs to raise. Offer such
  lines below the draft as labelled options; never embed them. Ask, don't declare.

## Show, don't describe, when the question is visual

For any decision whose answer is a layout, a density, a spacing, or a piece of copy in place, build a
rendered mockup and hand it over. A written list of options describing a layout is not a substitute, and
they will say so: on one UI session they asked to "visualise" at four separate decision points and rejected
two written option sets outright before any mockup existed. Once a render was on screen, each decision
came back in a single line.

Their sharpest contributions come off the render rather than the prose. The same session produced
"chaotic lines with different spacing" about a chip block, and "what does 'these are set for you' mean?"
about a caption -- neither of which any amount of description had surfaced.

**Build the mockup with the FIRST option set, not after a rejected round.** Keep text questions -- scope,
sequencing, which behaviour to pick -- in the terminal; take layout and copy to a render.

Two conditions on this, both learned the hard way. They will act on **measurements** taken from the mockup,
so the mockup must reproduce the real component rather than a simplified silhouette; omitting a small
element once produced a confident, wrong recommendation that they then chose. And check the render against
the real code before drawing conclusions from it -- render the worst case, not the default one.
