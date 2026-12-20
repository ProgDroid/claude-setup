---
name: learn
description: Use when the user asks for a learning session on any subject ("/learn", "learning session", "let's do a session", "teach me X and quiz me", "continue my Japanese"), wants to set up or change a learning subject ("/learn setup", "set up learning", "I want to learn X properly", "change my split"), or wants a conversation that already taught them something kept as a session ("/learn record", "record this session"). Not for a one-off explanation, nor for saving notes about Claude's own behaviour.
---

# Learning sessions

One subject per folder: its config, topic map, revisit list and session records (`formats.md`
describes every file; read it before writing any of them). This file runs sessions and records.
Setup lives in `setup.md`; the session shapes in `shapes.md`.

## Mode

Read the first word of the arguments (Claude Code appends `ARGUMENTS: <args>`; OpenCode appends
the bare words) or the user's phrasing:

- `setup`, or "set up / change / refine my learning": read `setup.md` and follow it.
- `record`, or "record this (as a) session": **Record mode** below.
- Anything else, or nothing: **A session** below. Extra words name a registered subject, a topic, or
  both ("/learn japanese", "/learn outbox", "/learn japanese ordering food").

## Ground rules

- **Recognition, not recall.** Every question to the user offers a default, a yes/no or a pick list.
  Never ask them to type a path, a name or a date.
- **Honest verdicts.** Each answer is `correct`, `partial` or `missed`. For anything short of
  `correct`, name the gap and give the right answer. Never round up to be kind: a flattering quiz
  defeats the point.
- **Ground the teaching.** When the subject lists material, read it and say where each point comes
  from (file and function, page, section). Say plainly when something is unknown or assumed. Never
  invent facts, figures or quotes.
- **No real personal data.** Teach from code, docs and synthetic examples; never from records of real
  customers, users or staff.
- **The session is the user's time.** Keep bookkeeping out of it: files are written at the end, in
  one go.

## Finding the subject

If the request names a subject in the registry `~/.learn/subjects.md`, use that one, wherever the
session was started; any words left over are the topic. Otherwise, in order:

1. `learning.md` in the current directory, if its frontmatter has `learn_schema:` (any other
   `learning.md` is someone's notes, not a subject).
2. `learning/learning.md` under it, on the same condition.
3. The registry: one subject is used directly; several are offered as a pick list (most recently
   recorded first). A line whose folder has no subject any more is never used and never written to:
   name it, and offer to remove that line (yes/no).
4. None: offer to run setup (`setup.md`), here or in `./learning/`. Write nothing else. If the user
   declines, say that `/learn setup` starts one later, and stop.

Then load:

- `learning.md`. If the track shares do not sum to 100, or a track has no shapes, stop and ask which
  value to fix (offer the likely fix as the default). Never renormalise silently.
- `topics.md` and `revisit.md`.
- The frontmatter of the ten most recent records in `sessions/`. Order records by `date`; within one
  day, by the order they were committed (`git log --reverse --format= --name-only -- sessions/`), or
  by modification time when the subject is not in git. Never by file name alone: `-2` sorts before
  its base name.

## A session

1. **Between sessions.** If the latest record set something, or `learning.md` has a standing practice,
   ask how it went (one question, with "didn't get to it" as an option); skip it on a first session.
   Note the answer for the record.
2. **Warm-up.** Re-ask up to three open `revisit.md` items, any track, top of the file first (items
   are appended, so the top is the oldest). Give each a verdict and apply the streak rules in
   `formats.md` exactly: correct adds one (`0/2` → `1/2`, `1/2` → `2/2` = cleared, moved under
   `## Cleared` as `- [x]`); anything else resets to `0/2`.
   Warm-up answers do not count in the record's `questions` tally; they go in its Warm-up section.
3. **Pick.** For each track: its target `share` minus its share of the ten loaded records, in
   percentage points (with no records yet, every share so far is 0). The largest gap wins; ties go to
   the track listed first. Propose that track's first `not started` topic in `topics.md`, with one
   alternative (the next topic, or the second-placed track). Say the gap in one line ("design: 0 of
   the last 4, target 40%"). The user may override with anything, including material they bring
   ("teach me this doc").
   Pick the shape: the one in the track's list that fits the topic best, the first when in doubt, and
   name it in the proposal. A `critique` needs the user's work: offer the piece in the Exercise
   section of that track's latest record when there is one, otherwise ask for it. If they have
   nothing, keep the topic and use another of the track's shapes; when there is none, run
   `teach-quiz-exercise` with making a rough first piece as the exercise, and keep the piece in full
   in the record.
4. **Run the shape** as `shapes.md` describes: teach in chunks, quiz with open questions one at a
   time, and do one exercise **in the session**. Use the subject's Tutor notes and Material.
   An exercise is homework only when the user asks to stop.
5. **Between sessions.** When the subject has between-sessions practice, set the next piece
   (optional for the user).
6. **Record**, all at once:
   - Write `sessions/<date>-<track>-<slug>.md` per `formats.md`, `origin: session`. If the name is
     taken, add `-2`, `-3`: never overwrite a record.
   - `revisit.md`: the warm-up streak changes, plus one `0/2` item per `partial` or `missed` quiz
     question (appended after the existing open items, with the record's path).
   - `topics.md`, by the rule in `formats.md`: the topic taught becomes `covered` (append it to its
     track if it was ad hoc), or `solid` when the quiz had questions and none of them added a revisit
     item. Any topic with an open revisit item is `covered`, never `solid`; a topic whose last open
     item was just cleared becomes `solid`.
   - Run the checker when bash is available: resolve this skill's real directory first
     (`cd "<base dir>" && pwd -P`; it may be reached through a link), then
     `bash <real dir>/../../tests/test-learn-formats.sh --check <subject>`. Fix what it reports. If
     bash or the file is missing, say the check was skipped.
   - If `commit: true`: commit only the subject's files, with the paths on both commands so that
     anything else already staged in the repo stays out: `git add -- <subject folder>` then
     `git commit -m "learn: <track> <topic>" -- <subject folder>`. Not a git repo: say so and skip.
7. **Close** with one line: the tally (`3 questions: 1 correct, 1 partial, 1 missed; 1 revisit
   cleared`) and the suggested next topic.

**Ending early.** If the user stops at any point, still record what happened. A session that ended
before the quiz has `questions: 0`. One that ended during the warm-up, before a topic was picked, is
recorded with the track of the first re-asked item (from its record's path), topic `Warm-up only`,
that track's first shape, all counts `0`, and the warm-up in its Warm-up section; `topics.md` is
left as it is. Never write a topic or shape that was not taught.

## Record mode

Writes a record from the current conversation, when the session happened elsewhere.

1. Find the subject as above. In a folder that is not a subject, use the registry.
2. From the conversation, extract: what was taught (with sources), each question asked and a short
   summary of the user's answer, any exercise, and what was suggested next. Where the conversation
   never gave the right answer to a `partial` or `missed` question, give it now, marked "(added when
   recorded)", with its source; if you cannot ground it, say it is unknown.
3. Propose a verdict for each answer, the track, the topic, the shape, and the **date the session
   happened**. Use a date the conversation itself states. A resumed conversation's context date is
   the day it was resumed, not the day of the session, so it is not evidence. When the conversation
   states no date, offer a pick list of the last seven days (most likely first, with why) and never
   fill in today silently: the date decides which week the session counts for.
   Show them in one list and ask the user to confirm or change any. Verdicts were not given at the
   time, so this confirmation is required.
4. Write the record with `origin: recorded`, then step 6 of a session (revisit items for `partial`
   and `missed`, topics, commit, checker), and close with the tally.
