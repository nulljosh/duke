# Duolingo on the iPhone and on the web

What differs, from what the runner has met so far (`scripts/run.mjs`, `docs/BENCHMARKS.md`, as of 2026-12-21). Math is the only course compared on both. For languages this covers the web only, which is what Joshua asked for. Nothing here says what the phone's language, chess or music paths hold.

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

## Languages on the web

The questions saved in `courses/`, counted by type on 2026-12-24. Each line is one unique question, so this shows what was saved, not how often Duolingo asks it.

| Question | Type | Saved | Example |
|---|---|---|---|
| Translate a word or sentence, either way | `translate` | 79,621 | "Is he still speaking?" is "Hala konuşuyor mu?" |
| Pick the word for a meaning | `assist` | 4,588 | "yesterday" is "נעכטן" |
| Pick the word that fits the gap | `gapFill` | 2,607 | "A bheil seann ___ agad?" takes "chat" |
| Pick the right card for a word | `select` | 2,349 | "the water" is "ka wai" |
| Give the word for a thing | `name` | 717 | "water" is "voda" |
| Fill gaps from a bank of words | `tapComplete` | 174 | "Il est ___ et elle est très intéressante !" takes "amusant" |
| Learn letters and how they sound | `characterIntro`, `characterSelect` and others | 161 | "אוי" is "oy" |
| Say what a phrase means in context | `definition` | 26 | "A method is the way that you choose to do things." is "how something is done" |
| Finish a sentence by its pattern | `patternTapComplete` | 19 | "Questa è nuova." takes "questa" |
| Find the part of a character | `svgPuzzle` | 1 | "加拿大" takes "拿" |

The web also gives these, and Duke plays or skips them, but `courses/` has no content from them:

- **Match the pairs.** They have no single answer, and `scripts/courses.py` only keeps questions that do.
- **Stories.** Each one mixes reading with four kinds of question: pick an answer, find a phrase, put words in order, and match pairs (`storyStep()` in `scripts/solver.js`).
- **Listening and speaking.** Duke reads the sentence aloud or presses skip.

## Music

The web does not serve it on this account (checked 2026-09-10, see "Won't fix" in `roadmap.md`).

## For Patois

Patois lives outside this repo. What Duke can hand it today:

- **Language questions:** `courses/<code>.jsonl`, one `{type, prompt, answer}` per line, about 90,000 lines over 27 languages. They come from web lessons. The deepest are Greek, Romanian, Polish and Klingon; Chinese, Arabic and Portuguese have under 25 lines each.
- **Lesson ideas from the phone:** the web math course lacks a talk with a coach, a real-life task, a story and a timed match. Those are formats to build, not content to copy.

**Check the language before using a line.** Some rows sit in the wrong file. Run `python3 scripts/courses.py` first: it moves the Greek and Hindi ones (850 lines, nearly all in `fr.jsonl`), the Turkish ones (eight of the ten lines in `zh.jsonl`) and the Yiddish ones with marked vowels (36 lines in `en.jsonl`, `fr.jsonl` and `nl.jsonl`) to their own files. It can't place the last 30, in `en.jsonl`, `es.jsonl`, `fr.jsonl` and `nl.jsonl`: they are in plain Hebrew letters, which can be Hebrew or Yiddish.

What to build in Patois, in this order. Skip any it already has:

1. **Fill the gap** and **pick the word**. The saved lines give the question and the answer, but not the wrong choices. Take those from other answers in the same file.
2. **Match the pairs.** Build the pairs from the `assist` lines, which are already a meaning and its word.
3. **Translate**, with a bank of words to tap first and typing later. The words come from the answer.
4. **Letters and sounds**, for languages with their own alphabet. Only Yiddish has enough saved lines to start from (108).
5. **Short stories** with a question every few lines. Write new ones, since none are saved.

Still to do: build these in the Patois repo.
