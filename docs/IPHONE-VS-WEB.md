# Duolingo on the iPhone and on the web

What differs, from what the runner recorded while finishing math in December 2026. It comes from Duolingo's course data and the runner's notes, not from looking at the app screen by screen.

## Math

| | Web | iPhone |
|---|---|---|
| Course size | 6,259 levels | 8,320 lessons, not counting Daily Refresh |
| Finished | 2026-12-20 20:44 | 2026-12-21 14:52 |
| Course map | Its own sections | The same skills in other sections. With the web at 100%, the phone still had 136 lessons open |
| Math Coach talks, life skills, stories | Can't open them | Plays them |
| Newer Match Madness | Fails with a server error (500) | Plays it |
| Some multistep lessons (unit 837) | Arrive with no questions, and lock every level after them | Not checked in the app |
| Chests on the path | Claims from the web's own reward list, so a chest on the phone's path is refused (400) | Has its own reward list |

Duolingo picks the course by user agent, and an old app version number gets an old course. How the runner plays the phone's course from the Mac is in `CLAUDE.md`, under "The iPhone has its own math course".

## Not compared yet

- Languages and chess: only the web's courses have been read.
- Music: the desktop web doesn't offer it on this account. The phone hasn't been checked.
- The app's own screens, which need iPhone Mirroring on the Mac.

## For Patois

The questions and answers Duke has saved are in `courses/<code>.jsonl`, one `{type, prompt, answer}` per line, written by `scripts/courses.py`. They come from playing on the web. Check the language before importing: `courses/es.jsonl` has answers from other languages mixed in (Hawaiian "nowemapa" for November and "ʻoliʻoli" for joyful, both also in `courses/hw.jsonl`).
