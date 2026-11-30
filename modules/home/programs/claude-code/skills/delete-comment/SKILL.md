---
name: delete-comment
description: Triage every code comment in a codebase or section, move what matters into issues and ADRs, delete the rest, and ratchet a lint rule against new ones.
argument-hint: "[path or section; blank for the whole codebase]"
disable-model-invocation: true
---

# Delete comment

**Triage** every comment in scope, **land** what is worth keeping somewhere better, delete the comment, then **ratchet** so the count only falls.

Scope is the path or section the user named, or every tracked source file when they named none.

## Policy

The **policy** decides which comments may stay. It is the repo's own written comment convention (`CLAUDE.md`, `AGENTS.md`, contributing guide, lint config), or the user's "Comments and Doc Comments" rule when the repo has none. Files the policy exempts are out of scope.

These stay whatever the policy says:

- **Comments a tool reads**: lint and type directives, shebangs, encoding lines, build tags (`//go:build`), bundler annotations (`/* @__PURE__ */`, `/* webpackChunkName: … */`), `/// <reference>`, doctests. Unsure whether something reads it? Find the consumer before you delete.
- **License and copyright headers.**

A `shortcut:` marker the policy allows is tracked debt, so it stays and is never an Excuse.

Doc comments the policy allows stay on their declaration, but triage what they say, sentence by sentence. Correct a Stale sentence when the policy requires the doc comment; treat Excuse and Decision Record sentences as below.

## Categories

| Category | Test | Action |
|---|---|---|
| **Tautology** | Repeats what the code already shows. Section banners count. | Delete |
| **Stale** | Describes code or behaviour that is gone. Commented-out code counts. | Delete |
| **Excuse** | Lets a hacky implementation stand: "for now", "workaround", TODO, FIXME, HACK. | File an issue to fix the hack, then delete |
| **Decision Record** | Documents an important, non-obvious decision. | Move it into an ADR, then delete |

- **Excuse or Decision Record?** Ask whether the code should change. Yes: Excuse, however well the comment argues. No, it is deliberately this way: Decision Record.
- **Stale** needs evidence: read the code the comment describes, and follow the names, links and versions it mentions.
- **A why too small for an ADR** (a magic number, an upstream bug with no fix yet) goes where the policy puts a why, such as doc comment remarks or a named constant. The ADR bar is in step 3.

## Steps

### 1. Inventory

List every comment in scope with its file, line and text, doc comments included. Use each language's parser or tokenizer (ESLint's `sourceCode.getAllComments()`, Python's `tokenize`, Go's `go/parser`): a text search mistakes URLs and strings for comments. Python docstrings are string literals, so collect them from the AST.

Keep two line counts, banned by the policy and allowed by it. A line counts only when it holds nothing but comment; a trailing comment counts as 0. Step 6 needs both.

If the scope is too big for one reviewable PR, take a batch of whole files and defer the rest. Finished files then sit at zero in the ratchet.

Done when every comment in scope is listed and every file is either in the batch or deferred.

### 2. Triage

Read each comment in the batch together with the code around it, and give it a category, "why too small for an ADR", or "stays" with the reason.

Done when no comment in the batch is unassigned.

### 3. Land

A comment is deleted only after its content has landed.

- **Decision Records**: use the repo's existing ADR folder and format. If it has none, load the `domain-modeling` skill and follow its `ADR-FORMAT.md`. Its three-part "When to offer an ADR" test is the bar in both cases. Write one ADR per decision, even when several comments describe it, and take the reasons from the comment and git history only. Where the policy allows doc comments, leave `See docs/adr/NNNN-slug.md` (the real path) in the declaration's doc comment, so the next editor finds the decision.
- **Excuses**: draft one issue per hack, even when the hack was copied to several places. Each names every location, what is hacky, what the comment said, and what fixed looks like. Use the tracker the repo uses and search it first: an open issue for the same hack is reused. Show the user all the drafts in one list and file the ones they approve.
- **Small whys**: move them where the policy puts them.

An Excuse with no issue (declined, no tracker, nobody there to approve) keeps its comment. It goes into the baseline, and its draft goes into the report.

Done when every Excuse and Decision Record has an issue URL, an ADR path, or a place in the baseline.

### 4. Delete

Delete the Tautology, Stale and landed comments. Leave every function you touch compliant with the policy. The hacks themselves are fixed under their issues, so this change leaves them alone.

Compare each touched file before and after with comments and docstrings stripped. The only differences allowed are whitespace, named constants from step 3 and the empty `{}` left by a JSX comment, which goes too. Then run the repo's type check, tests and build.

Done when the comparison is clean and the checks pass as they did before the sweep.

### 5. Ratchet

If the repo already has a comment rule with a baseline, extend it to this scope, lower the baseline and go to the proof.

Otherwise add a rule that bans every comment the policy bans, in this scope only, and allows exactly what Policy keeps. Run it as an error from the lint command CI already uses. After the sweep, freeze what is left as a committed baseline:

- **ESLint 9.24 or later**: write a local rule over `sourceCode.getAllComments()`, then run the repo's lint command with `--suppress-rule <plugin>/<rule>` and commit `eslint-suppressions.json`. ESLint then fails on new comments and on leftover suppressions, which `--prune-suppressions` removes. Check that CI doesn't pass `--pass-on-unpruned-suppressions`, which turns the second failure off.
- **Any other linter**: write a custom rule if its plugins can see comments and it has a per-file baseline. Otherwise write a small check script around the step 1 tokenizer, with a JSON baseline of comment counts per file. A file missing from the baseline has a limit of 0. The script fails when a count is above its limit, and also when it is below, until `--update` lowers the limit. `--update` can only lower. Add a test for it, and call it from the lint command.

Prove the rule with temporary edits, then revert them:

1. A banned comment in a file at zero: red.
2. One more banned comment in a file with a baseline, if any is left: red.
3. One baselined comment removed, baseline unchanged: red until the baseline is lowered.
4. An allowed doc comment and a tool directive: green.

Done when each applicable proof gives its expected result and lint is green on the final tree.

### 6. Report

- Comments per category, plus the small whys moved and the comments that stay.
- **Lines shed**: the net line change in the swept source files, which leaves out ADRs and the lint rule and counts any doc comments you added.
- **Lines left to shed**: the estimate for deleting every remaining banned comment, deferred files included. Give the lines of allowed doc comments as a separate number.
- Issue links, ADR paths, and unfiled issue drafts.
- The command that lowers the baseline, the deferred files, and the path to pass to the next `/delete-comment` run.
