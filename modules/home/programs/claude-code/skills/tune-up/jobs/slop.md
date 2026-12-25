# slop

**Readers** accuse code of being **slop**: lines the product would not miss. **Challengers** then try to prove each accused line is needed. What no challenger can save goes in the report. This job is read-only: the working tree ends exactly as it started, and the user decides what gets removed.

Scope is the path or section the user named, or the whole repo when they named none.

[`../references/slop-catalog.md`](../references/slop-catalog.md) defines the slop types, the test for each, and when a lookalike stays. Read it first. Every reader and challenger reads it too, so give them its absolute path.

## 1. Map

Collect once what every agent needs. The consumers, house rules and leads go in every brief:

- **Inventory**: every tracked source, test, script, build and config file in scope, with its line count. Leave out documentation, generated files, vendored code, lockfiles and recorded fixtures, and keep the list of what you left out.
- **Consumers**: who uses this code from outside the repo. Look for a published package, a plugin API, a template people fork, deployed clients that update on their own schedule, and stored data in an old format. This decides what counts as legacy. Where the repo can't tell you, assume the consumer exists and say so in the report.
- **House rules**: conventions in `CLAUDE.md`, `AGENTS.md`, the contributing guide, the lint config and the user's own global rules that require something the catalog would flag, such as a doc comment on every function. A house rule beats the catalog.
- **Leads**: output of the dead-code, clone and lint tools the repo already has set up. A lead still has to be read and challenged like any other finding.

The catalog is language-neutral. When the stack has junk of its own that it misses, search the web for real examples and add them to the brief.

Cut the inventory into batches of about 2,500 lines. Keep a module and its tests in one batch, because a hollow test only shows next to the code it tests.

Done when every inventory file is in exactly one batch.

## 2. Read

One reader per batch. It reads each file in full, paging through long ones, and returns:

- **Files**: each path with the number of lines it read. Leave the inventory's counts out of the brief, so that this number checks the reading.
- **Findings**: type, path, the exact line ranges that would go, the number of lines that would replace them, and one sentence on why the product would not miss them.
- **Bugs**: path and line, plus the input or state that gives the wrong result.
- **Roles**, when there is more than one batch: one line per function that does real work, with path, line, name and what it does.

A reader sees only its own batch, so copies spread across batches are invisible to it. When all readers are back, compare the **roles** of the whole repo and open the look-alikes side by side. The copies you confirm are findings too.

Done when the lines read match the inventory's line count for every file. Send a file that falls short back to a reader.

## 3. Challenge

Give every finding to an agent that did not make it, in batches. Its job is to prove the code is needed, searching the whole repo and not only the batch. Imports are one kind of caller. The others:

- **Config and manifests**: `package.json` `exports`, `bin` and `scripts`, plugin manifests, framework config, CI workflows, Dockerfiles, cron and service units.
- **Entry points by convention**: file-based routes, migrations, test setup files, anything a framework finds by name or folder.
- **Dynamic loading**: names built from strings, globs, registries, reflection, dependency injection, templates, and shell scripts that call it.
- **Outside consumers**: whatever the map found, plus commands the docs tell people to run.
- **History**: `git log -S` and `git blame` on the lines. A commit that added them to fix a real failure is a strong defence.

A caller that is itself slop, or a test that exists only to cover the accused code, defends nothing.

Each finding gets one verdict:

- **Slop**: no defence held. List the places searched.
- **Needed**: cite the path and line that needs it.
- **Unsure**: say what would settle it. It goes in the report, outside the line total.

Bugs get the opposite test: the challenger tries to show the code is right. A bug is **confirmed** when its failing case holds, **refuted** when it doesn't, and **unsure** when nobody could check it.

Done when every finding and bug has a verdict. A missing verdict means unchallenged, so send it again.

## 4. Tally

Count with a script over the line ranges, so that each line of each file counts once:

- When findings overlap, the line belongs to the one that removes the larger unit: file, then function, then statement.
- A finding's saving is its lines minus the lines that replace them. For copies, one copy stays.
- When dead code goes, the tests and fixtures only it used go with it. Count them there.
- Dependencies that can go get a count of their own, since each is only a line.

Then rate each finding's risk, taking the highest row that fits:

| Risk | Meaning |
|---|---|
| **Low** | Nothing that runs in production changes: comments, hollow tests, code nothing can reach |
| **Medium** | Running code changes, and tests that can fail cover it |
| **High** | Running code changes without such tests, or the change alters what a public interface accepts or returns, stored data, auth, money amounts or error handling at a boundary |

Done when the per-group lines add up to the total.

## 5. Report

Write every finding, with its verdict and evidence, to a file in the repo's git-ignored scratch folder (`.context/` in Ensemblr) or the temp directory when there is none. In the reply, give:

1. **The total**: lines that can go, out of the lines read, and dependencies that can go. Split the lines into code and comment-only, whichever finding they belong to: comments are the easiest to cut and simplify the least.
2. **The groups**, most lines first. A group is one type at one risk level, so the user can approve it whole: type, risk, findings, lines, the paths that hold most of it, and one typical example.
3. **Real bugs**, the confirmed ones, worst first, each with its failing case.
4. **Unsure**: findings and bugs, with what would settle each one.
5. **Coverage**: files read, files left out and why, and any consumer you assumed.

End by asking which groups to remove. For a comment group, name `/delete-comment`: it sweeps comments and keeps them from coming back. For a large hollow-test group, name `/tune-up tests`.

Done when `git status` matches what it showed before the audit.
