# Duolingo on the iPhone and on the web

What differs, from what the runner has met so far (`scripts/run.mjs`, `docs/BENCHMARKS.md`, as of 2026-12-21). Only math has been compared in detail. The language and chess paths have not been checked on the phone.

## Math

| | iPhone | Web |
|---|---|---|
| Course | Its own tree: same skills, other sections | Its own tree |
| Size | 8,320 lessons | 6,259 levels in 869 units |
| Math Coach talks (`math_tutor`) | Yes | Won't open |
| Life skills (`math_life_skill`) | Yes | Won't open |
| Stories (`math_story`) | Yes | Won't open |
| Newer Match Madness (`math_match_practice`) | Yes | Answers with a 500 |
| Path chests | Its own reward ids | Rejects the phone's ids with a 400 |

Duolingo picks the tree by user agent, and an old app version gets an old tree. The two sizes come from separate reads, so the gap between them is not a count of phone-only lessons.

Duke replaces the four phone-only kinds with a normal lesson on the same topic. The course reads as finished, but Duke never saw what those lessons ask, so there is no saved content from them.

## Music

The web does not serve it on this account (checked 2026-09-10, see "Won't fix" in `roadmap.md`). The phone has not been checked.

## For Patois

Patois lives outside this repo. What Duke can hand it today:

- **Language questions:** `courses/<code>.jsonl`, one `{type, prompt, answer}` per line, about 90,000 lines over 27 languages. They come from web lessons. The deepest are Greek, Romanian, Polish and Klingon; Chinese, Arabic and Portuguese have under 25 lines each.
- **Lesson ideas from the phone:** the web math course lacks a talk with a coach, a real-life task, a story and a timed match. Those are formats to build, not content to copy.

Still to do: look at the language and music paths on a real iPhone, then build the chosen formats in the Patois repo.
