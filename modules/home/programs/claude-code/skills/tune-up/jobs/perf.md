# perf

Run the win loop on the working premise that a **10x win** is hiding in the runtime and nobody has found it yet. PR label: `10WH (10x Win Hunt)`.

The premise sets how hard to look, and the numbers decide what is true. Report a 10x win only when it was measured, and say so plainly when the hunt ends without one.

## Set-up

Give the hunt to an agent of its own and stay outside it as the one who isn't satisfied. When it comes back with wins and none was measured at 10x, answer: these are good, none of them is the 10x one, keep hunting. Have it look in the places it passed over. Have the agents that own medium and high risk PRs bring the risk down where they can. When it runs in the background and your harness has a timer or a loop, check on it every hour or two and send it on when it has stalled.

The loop's dry rule still ends the hunt.

## Baseline

Measure what a user feels, on realistic data: cold start, time until the main screen is usable, the slowest common actions, memory after an hour, bytes sent and requests made per action. Profile before you theorise.

## Where to hunt

Startup, rendering, network, database, memory, background work. Give each its own agent. In each, ask what would make it ten times faster, which is usually not doing the work at all: work repeated per item, per render or per request; data loaded and never shown; steps that wait in line and could overlap; an index that is missing; something computed at run time that never changes.

## Conditions

Measure every win, before and after, in bad conditions too: a huge account, a slow network, an old device, a connection that drops halfway. A win that makes one of these worse is a trade-off. Put it in the PR's risk line.
