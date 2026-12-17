# Testing Requirements

## Minimum Test Coverage: 80%

Test Types (ALL required):
1. **Unit Tests** - Individual functions, utilities, components
2. **Integration Tests** - API endpoints, database operations
3. **E2E Tests** - Critical user flows (framework chosen per language)

## Test Runs Are Expensive

A full suite on a large repo (Ensemblr's, for one) saturates the machine for
minutes and stalls the user and every other agent on it. Run tests
**conservatively**: each run answers one question about code you just
changed.

1. **While writing code**: type-check or compile the touched package at most.
2. **After a meaningful chunk** (a feature slice, a fixed bug, a refactored
   module): run the **targeted** tests for that chunk, scoped to the test file,
   test name or single package that covers it.
3. **During review fixes**: rerun only the targeted tests each fix touches.
4. **At the very end**, after every review is in and every fix is made: run the
   repo's sign-off check or full suite **once**, and read coverage from that
   run. E2E suites run here too, unless the change is inside one flow: then
   its one spec runs at step 2.
5. **When the final run fails**: fix, rerun the failing tests targeted, then
   the final run once more.

- The repo names its targeted and full commands: check its `CLAUDE.md` or
  `AGENTS.md`, `justfile`, `Makefile` or `package.json` scripts before the
  first run.
- A sub-agent runs targeted tests only. The final run belongs to the root
  session, once, after the sub-agents' work is merged.

## Test-Driven Development

Build features and fix bugs test-first: call the Skill tool with `tdd`. It owns
the red → green loop, where tests go (seams agreed with the user up front) and
what makes a test worth keeping. Each cycle of the loop runs only the test it
is writing.

## Troubleshooting Test Failures

1. Cause unclear: call the Skill tool with `diagnosing-bugs`
2. Check test isolation
3. Verify mocks are correct
4. Fix implementation, not tests (unless tests are wrong)
