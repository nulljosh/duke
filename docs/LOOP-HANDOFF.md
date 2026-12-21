# Duke loop handoff (2026-12-21, 13:20)

## What the loop is
A check every 20 minutes until the iPhone's Duolingo math course is at 100 percent. Then it refreshes the graph from the phone's numbers. It only reads the runner (port 8737 /state and the logs). It does not restart the runner.

## Where things stand
- Duolingo Math on the web: finished, 6,259 of 6,259 levels, 869 units (20:44 on 2026-12-20).
- Duolingo Math on the iPhone: in progress. About 130 lessons were left at 13:10 on 2026-12-21, and the runner is playing it now. Lesson types the web cannot open (Math Coach, life skills, stories, newer Match Madness) play as a normal lesson on the same topic.
- Chess: finished, 2,221 of 2,221 levels (11:52 on 2026-12-21). Overnight the chess stall lost about four hours; the fix tells puzzles apart by board and answer, and the stall guard counts XP only. Five other languages also reached 100 percent today: Navajo, Swahili, Haitian Creole, Welsh and Romanian.
- Account safety: if Duolingo signs Duke out, GitHub opens an issue assigned to Joshua. Issue 8 is closed.
- Mac app: Recent lessons list, and play time and last played from Steam. Issues 39 and 59 are closed.
- Open until the light and dark pictures are checked (GitHub Mac run queued): issues 61, 62, 75 and 76.
- Tripwire is now Trippy at ~/Documents/Code/trippy; the vault page keeps its filename.

## Next, in order
1. Every 20 minutes: read the iPhone's math progress from the runner and the log. If a lesson fails to open, read the logged error before changing code.
2. When the iPhone's math course reaches 100 percent: write that in docs/BENCHMARKS.md, the vault duke page and the master.md Duke row, then refresh the graph from the phone's numbers.
3. When the GitHub Mac run finishes: check the light and dark pictures, then close issues 61, 62, 75 and 76 if they pass.
4. games/stardew edits in the working tree belong to another session, not this loop. Leave them alone.

## Restart prompt
```
/loop until the iPhone's math course is at 100%; then refresh the graph
```
