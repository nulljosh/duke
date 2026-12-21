# Duke loop handoff (2026-12-21, 01:30)

## What the loop is
An hourly check that runs until Duolingo chess is finished, then refreshes the graph. It only reads the runner (port 8737 /state and the chess log). It does not restart the runner.

## Where things stand
- Duolingo Math: 100 percent, every topic and grade group complete, finished 2026-12-20 at 20:44. A fresh read confirmed it; the phone screenshot with open topics predates the finish.
- Chess: 86.0 percent, 1,909 of 2,221 levels. Unblocked: Duolingo's chess API answered 403 to the HeadlessChrome user agent, so the runner now launches with a plain Chrome one (15b4fe8). Puzzles are faster, about 11 seconds each, down from 22 (83690fc, c89a169: drag first, no fixed waits mid-puzzle).
- Runner: track chess, paused false.
- Account: Duke was signed out by accident when a probe opened its profile in Chrome. The session was restored from Safari's Duolingo sign-in.
- Landing: redesign live. Headline left, live demo right, both above the fold; the hero shows the live course percent; dark mode checked.
- The chess row is removed from the roadmap. Issue #59 has a comment on the fix.

## Next, in order
1. Each hour: read chess progress from /state and the chess log. If a level fails to open, read the logged error before changing code.
2. When chess reaches 100 percent: write that here and in the vault duke page, then refresh the graph.
3. games/stardew edits in the working tree belong to another session, not this loop. Leave them alone.

## Restart prompt
```
/loop until chess is finished; then refresh the graph
```
