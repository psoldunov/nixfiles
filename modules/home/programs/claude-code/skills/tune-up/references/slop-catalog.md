# Slop catalog

Eight types. Each has a **test**, the **forms** it takes in LLM-written code, and when a lookalike **stays**. The forms show where to look; the test decides. A finding names one type. When two fit, take the one that removes more.

Judge the code, not who wrote it: the same junk from a human is a finding too.

## Hollow test

A test that can't fail when the code breaks.

**Test**: name one plausible bug in the code under test that turns this test red. If there is none, it is hollow.

**Forms**

- **Asserts the mock**: replaces the unit under test, or only checks that a mock was called the way the test wired it.
- **Recomputes the answer**: `expect(tax(100)).toBe(100 * 0.06)`, or builds the expected value with the helper being tested.
- **Checks presence only**: `toBeDefined()`, `is not None`, `not.toThrow()` on code that could not do otherwise.
- **Never asserts**: no assertion, an async assertion nobody awaits, or an assertion in a branch or callback that never runs.
- **Tests somebody else's code**: the type system, the framework, the standard library, a constant's own value.
- **Greps the source**: opens the source file and asserts on its text.
- **Guards a ghost**: checks that a removed feature is still gone, or that a finished migration ran.
- **Never runs**: skipped, commented out, or outside the pattern the runner collects.
- **Freezes output**: a large snapshot that gets updated wholesale whenever it fails.
- **Repeats another test**: same behaviour, same branch, different name. Keep the one closest to what a caller sees.

**Stays**: a test added with a fix for a real failure; a negative check that is a security or contract guarantee ("anonymous users get 401"); a smoke test where starting up is the behaviour.

## Dead code

Code no shipped path reaches.

**Test**: starting from the real entry points, can anything reach it? Its own tests don't count.

**Forms**

- Exports, parameters, options, config keys and dependencies nothing uses.
- Modules kept alive only by their own tests. These are often the largest cut in the repo.
- **No-op subsystems**: wired through models, storage and UI, but doing nothing, such as a toggle fixed at "unavailable" or a method that only logs.
- Leftover drafts: `_new`, `V2`, `.bak`, a second implementation nobody switched to, stubs that return a placeholder.
- Debug and automation harnesses inside shipping code.

**Stays**: anything reached by name, config or convention, and the public interface of something other people install.

## Phantom legacy

Support for an old form that nobody has.

**Test**: was the old form ever released, stored or sent to someone who still has it? Check tags, published versions, migrations and the date it was replaced. An old form that lived only inside one branch or one afternoon has no users.

**Forms**

- Aliases, re-exports and wrappers under the old name, with no caller left.
- Readers that accept both the old and the new shape when only the new one was ever written.
- Deprecated parameters, and branches for versions the project no longer supports or never shipped.
- Flags that have one value everywhere, with the other branch still in place.
- Tombstones: `// removed: old handler`, a variable renamed to `_unused` instead of deleted.

**Stays**: the old form is in a released version, in stored data, in a public URL, or in a client that updates on its own schedule.

## Impossible case

Handling for something that can't happen.

**Test**: trace the value back to where it is created. If every path there already rules the case out, the handling is slop.

**Forms**

- Null checks and optional chaining on values the type or the previous line guarantees, such as a null check after a finder that throws.
- The same validation repeated in every layer behind the boundary that already did it.
- Two guards on one operation: `existsSync()` and a `try`/`catch` around the same read.
- `try`/`catch` around code that can't throw, or a `catch` that rethrows unchanged.
- A default branch for a union that is already covered in full.
- Retries of something deterministic.

**Stays**: the value crosses a trust boundary (user input, network, disk, environment, database, an `any` or a cast); the declared type is known to be wrong; an exhaustiveness check that makes the compiler catch new cases.

**Look for the bug**: a `catch` that swallows, logs and carries on, or returns a made-up fallback handles a case that *does* happen, and hides it. Report it as a bug. Broad catches are the most common smell AI commits add.

## Empty layer

Indirection that adds a hop and nothing else.

**Test**: inline it in your head. If callers get shorter or stay the same and no decision is lost, it is empty.

**Forms**

- Functions, methods, hooks and components that forward their arguments unchanged.
- An interface with one implementation, a factory with one product, a manager, service or registry for one case.
- A class with one method and no state.
- State that mirrors other state, with code to keep the two in step.
- Pass-through files that only re-export, when callers could import the source.

**Stays**: it holds a default, a policy, a type narrowing or an error translation; a second implementation or a test fake uses it today; it is the seam a plugin or a house rule requires.

## Copy

The same logic written more than once.

**Test**: if the rule changed, would every copy have to change with it?

**Forms**

- Near-identical functions, components or types in different modules, each written without seeing the others.
- A new helper for something the repo, the standard library or an installed dependency already does.
- One snippet retyped inline everywhere, such as `error instanceof Error ? error.message : String(error)`.
- Setup blocks pasted from test to test.

**Stays**: code that looks alike today but changes for different reasons; packages kept apart on purpose; short repetition that keeps a test readable.

**Look for the bug**: diff the copies. When one has a fix or an edge case the others lack, the others have a bug.

## Echo comment

A comment that says what the code already says.

**Test**: delete it. If a reader of the code loses nothing, it was an echo.

**Forms**

- Narration of the next line, and section banners over a few lines of code.
- Change notes that belong in git: "now uses X instead of Y", "added per review", "refactored for clarity".
- Doc blocks that restate the signature.
- Commented-out code.

**Stays**: what the repo's comment policy requires; comments a tool reads; licence headers; the reason behind a choice; markers for tracked debt such as `shortcut:`.

## Long way round

More lines than the language needs.

**Test**: is there an idiomatic form that is shorter and just as clear at first glance?

**Forms**

- `if (x) return true; else return false`, `x ? x : y`, `flag === true` on a boolean.
- A variable declared on one line and returned on the next.
- A hand-written loop that rebuilds `filter`, `map` or a comprehension.
- `async` functions that never await, type annotations the compiler infers, copies of data nobody changes.

**Stays**: a name that explains a hard expression; an explicit form the house style asks for.

Report this type as one finding per file, or one for the whole repo when the same form repeats. Single instances are not worth a line each.

## Sources

Collected 2026-12-25. Check them again when refreshing the catalog.

- [Theo's slop audit prompt](https://x.com/theo/status/2136193762397438207): the method, and the first six types it lists.
- [SlopCodeBench](https://arxiv.org/abs/2603.24755) and [slopcheck's TypeScript rules](https://github.com/godagoo/slopcheck-deslop/tree/main/rules): long way round, double guards, log-and-continue catches, all mined from real agent code.
- [AI-generated code in the wild](https://arxiv.org/abs/2603.28592): 302,600 AI commits. Broad exception handling is the most frequent issue, unused variables and arguments come next.
- [More Code, Less Reuse](https://arxiv.org/abs/2601.21276): agents skip existing helpers more often than people do.
- [Do AI-Generated Tests Verify Anything?](https://arxiv.org/abs/2612.22284): up to 30% of assertions check presence only, and files with full line coverage kill no mutants.
- [prune-tests](https://github.com/henkisdabro/wookstar-claude-plugins/tree/main/plugins/prune-tests) and [Rudder's test purge](https://github.com/exla-ai/rudder/pull/78): ghosts, copies, and 43,650 lines of unreachable code kept alive with its tests.
- [Debloating the AI-grown codebase](https://dev.to/maximsaplin/debloating-the-ai-grown-codebase-2om): no-op subsystems, mirrored state, harnesses in shipping code.
- [code-slop](https://github.com/AsyrafHussin/agent-skills/tree/main/skills/code-slop): empty layers, impossible nulls, tests that mirror the code.
