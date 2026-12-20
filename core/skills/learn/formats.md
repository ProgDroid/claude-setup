# The subject's files

The single description of every file the `learn` skill reads and writes. `SKILL.md` and `setup.md`
point here instead of repeating it. `core/tests/test-learn-formats.sh --check <subject>` checks a
subject against this page; its fixtures in `core/tests/learn-fixtures/` are complete examples.

A subject is a folder:

```
<subject>/
  learning.md          config: frontmatter + prose sections
  topics.md            topic map per track, with status
  revisit.md           questions to ask again
  sessions/            one record per session: YYYY-MM-DD-<track>-<slug>.md
  setup/               one record per setup run: YYYY-MM-DD.md
```

Dates inside the files' prose follow the user's convention. Dates in frontmatter and file names are
always `YYYY-MM-DD`, because other tools parse them.

## `learning.md`

```markdown
---
learn_schema: 1
subject: board-games
weekly_min: 1
commit: true
tracks:
  - id: strategy
    name: Strategy fundamentals
    share: 60
    shapes: [teach-quiz-exercise, analysis]
  - id: design
    name: Game design
    share: 40
    shapes: [critique]
---

## Why and outcomes

Win more often at medium-weight games, and design a small game of my own within a year.

## Starting point

- strategy: knows the rules of a dozen games, no theory.
- design: has never designed a game.

## Material

- strategy: none; from Claude's knowledge, cite sources.
- design: ./designs/ (my own drafts).

## Between sessions

Play one two-player game a week and note one decision I doubted.

## Tutor notes

Short chunks. One worked example before every exercise.
```

Rules (the checker enforces the first five):

- `learn_schema` is `1`. A change to any frontmatter key or to the record frontmatter below bumps it.
- `weekly_min` is a whole number (0 = no minimum). `commit` is `true` or `false`: whether the skill
  commits the subject's files after each session and setup run.
- Track `id`s are unique, short, and made of lower-case letters, digits and hyphens; they appear in
  record file names and frontmatter.
- `share`s are whole percentages (no leading zeros) that sum to exactly 100. A track that has session
  records is retired at `share: 0`, never deleted or renamed, so its records stay valid.
- `shapes` come from: `teach-quiz-exercise`, `conversation`, `critique`, `analysis` (see `shapes.md`).
- The five prose sections are always present; a section with nothing to say says "none yet".
- Paths under Material are absolute, or relative to the subject folder.

## `topics.md`

```markdown
# Topics

## strategy: Strategy fundamentals

- Tempo and action economy: covered
- Engine building versus points rush: solid
- Reading the table: not started

## design: Game design

- Core loops: not started
```

One `##` heading per track (`<id>: <name>`), in the order of `learning.md`. Each topic is
`- <topic>: <status>`, status one of:

- `not started`;
- `covered`: taught at least once, and either never quizzed or with an open revisit item from it;
- `solid`: quizzed, and no open revisit item points at one of its records. A topic whose quiz was
  all correct is `solid` straight away; a new open item from it sends it back to `covered`.

Order within a track is the teaching order: the session picks the first `not started` topic. Topics
brought ad hoc are appended when recorded.

## `revisit.md`

```markdown
# Revisit

- [ ] What is action economy? (sessions/2027-01-04-strategy-tempo.md) 0/2
- [ ] Why does an early engine lose to a points rush in a short game? (sessions/2027-01-06-strategy-engines.md) 1/2

## Cleared

- [x] Name one way to read an opponent's plan from their tableau. (sessions/2027-01-04-strategy-tempo.md) 2/2
```

- Every `partial` or `missed` question is added as an open item, streak `0/2`, oldest first.
- Re-asked correctly: streak + 1. At `2/2` the line becomes `- [x]` and moves under `## Cleared`.
- Re-asked and not correct: streak back to `0/2`; the line stays where it is.
- Open lines end in ` 0/2` or ` 1/2`; cleared lines end in ` 2/2`.

## Session records: `sessions/YYYY-MM-DD-<track>-<slug>.md`

```markdown
---
learn_schema: 1
date: 2027-01-06
track: strategy
topic: Engine building versus points rush
shape: teach-quiz-exercise
origin: session
questions: 4
correct: 2
partial: 1
missed: 1
---

## Warm-up

Each revisit item re-asked: the question, the verdict, the new streak. "None" when there was none.
Not counted in `questions`.

## Taught

- An engine pays off only when the game is long enough to run it (source: ...).

## Questions

1. Why does an early engine lose to a points rush in a short game?
   Answer: "the rush ends it before the engine pays". Verdict: correct.
2. ...
   Answer: ... Verdict: partial. Gap: ... Right answer: ...

## Exercise

Prompt, the user's answer, feedback. "None" when there was none.

## Between sessions

What was checked from last time, and what was set for next time. "Nothing set" otherwise.

## Next

A suggested follow-up topic.
```

- The frontmatter is a contract other tools read (a weekly nudge counts records by `date`): exactly
  these keys, in this order. Line 1 is `---` (no byte-order mark); each key starts its line and is
  followed by `: ` and a bare value (no quotes, no inline `#` comments); a closing `---` ends the
  block. LF or CRLF line endings are both fine. In `learning.md`, track items are indented two
  spaces under `tracks:` and `shapes` is a one-line list, `[a, b]`.
- `date` is a real calendar date: the day the session happened, in the user's local time, even when
  it is recorded later. The file name starts with the same date.
- `origin` is `session`, or `recorded` for a record written from another conversation.
- `correct + partial + missed = questions`, counting the quiz only (warm-up re-asks are in the Warm-up
  section). A session ended before any quiz has all four at `0`.
- `<slug>` is a few lower-case words from the topic joined by hyphens. If the file name is taken,
  add `-2`, `-3`, and so on; never overwrite a record.

## Setup records: `setup/YYYY-MM-DD.md`

Free prose: on the first run every answer, on a rerun only what changed (old and new value). Two
runs on one day: add `-2` as for session records.

## The registry: `~/.learn/subjects.md`

```markdown
# Learning subjects

- board-games: /home/me/learning/board-games
```

One line per subject, `- <subject>: <absolute path>` (on Windows as `C:/...`; everything after the
first `: ` is the path), appended by setup. It lets a session started in any folder find its subject.
