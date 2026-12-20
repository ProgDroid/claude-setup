# Setting up a subject

Turns "what do I want to learn, and how" into a subject folder, through the same questions every
time. A rerun on an existing subject refines it. Read `formats.md` before writing anything.

Ground rules from `SKILL.md` apply: every question offers a default or a pick list. Ask one step at
a time, propose before asking, and keep each step short. If the user brought answers with them (a
pasted brief, notes from an earlier conversation), offer those as the defaults and only confirm.

**Quick setup.** On a first run, after step 1, offer two ways on (pick list): **draft it all** (the
default) or **go step by step**. For a draft, work out steps 2 to 9 yourself, show the whole subject in
one message (starting point, tracks and split, material, shapes, cadence, between sessions, topic
map, tutor notes, and whether sessions are committed), mark which parts are guesses, and ask once for
changes or a yes. Write nothing before that yes; "yes, but change X" is a yes: apply X, write, and
say in the closing line how you read it.

**Quick rerun.** Show the current answers in one message and ask what to change. When the change forces
more (a new track needs a starting point, material, shapes and topics), propose all of it in one
message and ask once. The same rules hold: nothing is written before a yes, and the closing line says
how you read anything ambiguous.

## 0. Where, and new or rerun

- A subject in the current directory or in `./learning/` under it: this is a **rerun** of it. Change
  only what the user changes.
- Otherwise, when the registry has subjects, do not pick one silently. Offer a pick list: **start a new
  subject** (the default), or **refine** one of the registered subjects by name. With an empty
  registry it is a new subject: go straight to step 1.
- New subject: ask step 1 first, then propose a short lower-case name from the answer together with the
  folder: `~/learning/<name>/` (the default), `./learning/` under the current directory (when the
  subject belongs to the repo there), or the current directory itself. Offer quick setup in the same
  message.
- Rerun: also read the records in `setup/`, where the latest answer wins (within a day, `-2` is later
  than the base name); they hold what `learning.md` has no field for (the reminder, the calendar block).

## The steps

1. **Why and outcome.** "What do you want to be able to do in 6–12 months that you can't today?"
   This one is open: their words go into "Why and outcomes" as they said them. Follow up once if it
   is vague ("what would show you it worked?").
2. **Starting point.** Propose what they probably already know per area from step 1 and what you
   can see (their repos, notes); they correct it. Early sessions are pitched from this.
3. **Tracks and split.** Propose two to four tracks from steps 1–2, each with a short `id`, a name
   and a share, plus an optional wildcard track (things worth knowing that fit no track). Shares are
   whole numbers summing to 100. Say what each track would cover in one line. On a rerun, a track
   that already has session records is never deleted or renamed: it is retired at `share: 0`, so old
   records stay valid. A track with no records may be removed.
4. **Material** per track: repos or folders (absolute paths), docs or connectors to read, their own
   files, or "none: from Claude's knowledge, cite sources".
   For a track about things that move (markets, politics, versions), name the live sources a session
   should read: a connector, a site, or web search.
5. **Shapes** per track, from `shapes.md`: propose the fitting ones (concepts:
   `teach-quiz-exercise`; languages: `conversation`; their own work: `critique`; worked examples:
   `analysis`). The first listed is the default for that track.
6. **Cadence.** Weekly minimum (default 1; more sessions are always welcome). Ask whether something
   should prompt them: suggest a private recurring calendar block, and say what to create (day, time,
   private), but never create calendar events from here. Note any reminder tool they use; it can
   count records by their `date`.
7. **Between sessions.** Practice outside sessions that complements them: an app, drills (kana and
   kanji, scales), reading, a weekly game. "Not known yet" is fine; sessions can add it later.
8. **First topic map.** Draft `topics.md`: per track, in teaching order, eight to fifteen topics,
   all `not started` (or `covered` where step 2 says they know it). When a track's material is a
   codebase or docs, read enough of it to name topics that exist there; never invent components.
   Show the draft; they edit it.
9. **Tutor notes.** Propose style notes (pace, chunk size, exercise flavour, language of instruction)
   from the conversation so far and from what you can already see about how they learn (memory, their
   instructions files, notes they keep); they confirm.

## Writing

All at once, after the last step. **On a rerun, edit only the lines whose answers changed**: never
rewrite `revisit.md`, existing topics and their statuses, or anything in `sessions/`.

- `learning.md` (frontmatter and the five prose sections), `topics.md`, `revisit.md` with only its
  `# Revisit` heading and an empty `## Cleared` section, an empty `sessions/` (with a `.gitkeep`),
  and `setup/<today>.md`: every answer on a first run; on a rerun only what changed, old and new.
- Registry: add `- <subject>: <absolute path>` to `~/.learn/subjects.md` (create it with a
  `# Learning subjects` heading). If the subject's line exists with another path, replace it; never
  add a duplicate.
- Run the checker as `SKILL.md` step 6 describes and fix what it reports.
- Git, when `commit: true` (the default; ask once on a first run):
  - The folder is inside a git repository (`git -C <folder> rev-parse --show-toplevel` succeeds):
    do not create another one. Commit only the subject's paths
    (`git add -- <subject folder>` then `git commit -m "<message>" -- <subject folder>`), so nothing
    else staged in that repo goes in.
  - Otherwise `git init` the folder, then commit.
  - Message: `learn: set up <subject>` or `learn: refine <subject>`.

Close with one line: where the subject lives, the split, and "run /learn to start".
