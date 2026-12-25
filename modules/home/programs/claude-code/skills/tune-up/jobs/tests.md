# tests

Purge the tests that guard nothing, fix the ones that fail for no reason, and prove that CI got faster. The job ends with one PR that carries before and after numbers.

## 1. Baseline

- **Time**: the full suite, in total and per test file, and the wall time of CI over the last 30 days.
- **Flakes**: run the full suite ten times, one after another, on unchanged code and an otherwise idle machine. A test that both passed and failed is a flake. These runs are what the job is for, so they stand above a house rule to run suites sparingly.
- **False alarms**: how many of those ten runs failed. For CI, how many runs of the last 30 days passed only after a re-run: list them all with `gh run list --json databaseId,attempt,conclusion`, since one that passed in the end is no longer listed as a failure, and keep those with `attempt` above 1.

Stop and tell the user when a test fails all ten times. A suite that is red to begin with hides a broken test behind a bad one.

## 2. Find the good tests

Look for tests that caught something, in CI failures on real PRs and in the agents' own local runs over the last 30 days ([`../references/transcripts.md`](../references/transcripts.md)). A test caught a mistake when it failed and the fix changed the code under test. When the fix changed the test itself, or nothing changed, it caught nothing.

Mark these **good**, with the PR or session as evidence. So are tests added together with a bug fix. A good test is never deleted. If it is slow or flaky, repair it.

## 3. Mark the rest

Split the other tests among many small, cheap agents. Each reads the test and the code it covers, and marks it by the **Hollow test** section of [`../references/slop-catalog.md`](../references/slop-catalog.md):

- **Keep**: name a plausible bug that turns it red.
- **Trim**: it guards something, but with setup, cases or snapshots it doesn't need.
- **Delete**: it can't fail, repeats what the types prove, tests the framework, checks that a removed feature is gone, or repeats another test.

A challenger takes every **delete** and tries to name the bug only this test would catch. For a close call, break the code on purpose, once, in a scratch worktree and run the test: if it goes red, it stays.

## 4. Change

- Delete and trim as marked, along with the helpers, fixtures and mocks only those tests used.
- Report production code that only deleted tests reached. Remove it in this PR when nothing else can reach it by the caller list in [`slop.md`](slop.md), step 3.
- Fix each flake at its cause: shared state, real time, order, ports, load on the machine. Sometimes the cause is a real bug in the product. A retry is not a fix.
- Speed up the slowest files that stay.

## 5. Prove it

Run the suite ten times again. Then compare the CI wall time of this PR's own runs with the 30-day median, not only suite time: other jobs may be what CI waits for. If it did not drop, find out what holds it up with [`ci.md`](ci.md) and fix that in this PR too.

Done when the PR shows, before and after: number of tests, suite time, CI wall time, failed runs out of ten, and lines removed. List the good tests with their evidence, the close calls and how each was settled, and any real bug a flake was hiding.
