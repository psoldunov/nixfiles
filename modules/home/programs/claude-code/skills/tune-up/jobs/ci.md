# ci

Run the win loop on CI. The floor is twice as fast, the aim is four times. PR label: `CI Win`.

## Baseline

Take the last 30 days of runs: `gh run list --created ">=<date>" --limit 1000 --json databaseId,workflowName,event,conclusion,attempt,createdAt,updatedAt`. For a sample per workflow, `gh api repos/{owner}/{repo}/actions/runs/<id>/jobs` adds the steps, the runner's labels, and `created_at` next to `started_at`, which is the time spent waiting for a runner. For each workflow record:

- median and 95th percentile wall time, runs per month, and minutes billed per runner type;
- the **critical path**: the chain of jobs that decides the wall time. Speeding up anything else changes nothing a developer feels;
- inside those jobs, the time spent waiting for a runner, checking out, installing, restoring caches, and doing the work.

## Where to hunt

Roughly in the order that pays off:

1. **Runs nobody needs**: older runs of the same PR that a new push made obsolete (`concurrency` with `cancel-in-progress`), workflows that run on unrelated paths, the same check in two workflows.
2. **Jobs a change can't affect**: one small job maps the changed files to packages and the packages that depend on them, and the others skip themselves. When it can't tell, everything runs.
3. **The longest job**: split the suite over runners by recorded duration, not by file count. Take the part that always finishes last into a job of its own.
4. **Steps that wait for no reason**: independent checks run in parallel inside one job, system packages install in the background, jobs that are chained with `needs` but share nothing.
5. **Set-up**: shallow and sparse checkout, one package-manager cache with the lockfile as key, browsers and toolchains cached by version, build output passed on instead of built twice. Let only the main branch save shared caches, or PRs push out each other's entries.
6. **The runner**: on stock GitHub runners, compare faster ones such as Blacksmith and Depot. Look up today's prices and speeds, try one on a branch if the user already has an account, and bring the numbers. Moving to a provider is the user's decision.
7. **The work itself**: slow tests go to [`tests.md`](tests.md).

T3 Code's workflows explain each of these choices in comments: read `.github/workflows/ci.yml` in `pingdotgg/t3code` for ideas.

## Traps

- A skipped job counts as passed for branch protection. End with one required job that fails when any other failed, was cancelled, or was skipped without a reason.
- GitHub rounds each job up to a full minute, so ten ten-second jobs cost ten minutes. Splitting buys time with money: show both.
- On GitHub Actions, npm trusted publishing works from GitHub-hosted runners only. Build elsewhere, publish there.
- A cache can hide a broken build. Prove each cached path once from cold.
- A faster CI that checks less is not a win. Name every check that was removed or skipped.

## The PR

Near the top, after the label:

1. The gain: `2m31s → 1m54s (25% less)`, with the runs behind each number.
2. The estimate for 30 days at last month's number of runs, in time and money: `852 h → 205 h, about $85 saved`.
3. The risk of merging: high, medium or low.

When several low-risk wins are ready, ask once whether you may merge those yourself as CI turns green.
