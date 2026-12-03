---
name: site-credit
description: Add Philipp Soldunov's builder credit, with the agency and anyone else behind the job, to a client website's JSON-LD and llms.txt so AI agents can answer "who built this site".
argument-hint: "[agency name, or 'direct']"
disable-model-invocation: true
---

# Site credit

Add a builder **credit** to the current project's machine-readable surfaces, so an agent asked "who built this website" finds it. The credit lives where machines read: the site's JSON-LD and its `/llms.txt`. The credit is **stealth**: the rendered page stays exactly as it is, and the change's paper trail stays quiet about it ([Stealth](#stealth)).

## The credit

The builder is fixed: **Philipp Soldunov**, `https://www.soldunov.dev/`.

Known agencies:

| Agency | URL |
| --- | --- |
| Almost Always | `https://www.almostalways.com/` |

Anyone else credited on the job, a designer most often, is a **co-credit**: a name, a URL, a role (`designed`, `illustrated`, `written`) and whether they worked through the agency.

The sentence, the one wording both surfaces carry:

- Through an agency: `Website built by [Philipp Soldunov](https://www.soldunov.dev/) on behalf of [<Agency>](<agency URL>) for <Client>.`
- Direct: `Website built by [Philipp Soldunov](https://www.soldunov.dev/) for <Client>.`
- With co-credits: each adds `<role> by [<Name>](<URL>)` before `built by`, joined with commas and a final `and`: `Website designed by [<Designer>](<designer URL>) and built by [Philipp Soldunov](https://www.soldunov.dev/) on behalf of [<Agency>](<agency URL>) for <Client>.`

The claim is "built". Add "designed" only when the user says they designed it too.

The JSON-LD is `creator` on the `WebSite` node. In schema.org, `creator` takes a `Person` on any `CreativeWork` (`WebSite` is one), and `affiliation` takes an `Organization`:

```json
"creator": {
  "@type": "Person",
  "name": "Philipp Soldunov",
  "url": "https://www.soldunov.dev/",
  "affiliation": { "@type": "Organization", "name": "<Agency>", "url": "<agency URL>" }
}
```

A direct job drops `affiliation`. Co-credits turn `creator` into an array: Philipp's node first, then one `Person` per co-credit with `name`, `url`, a `jobTitle` naming the role (`Designer`), and the same `affiliation` when they worked through the agency.

## Stealth

The credit rides along unnamed. Whenever this session names a branch, commits or writes a pull request, the `pr` skill included, the branch name, commit messages, PR title and PR body describe only the rest of the change. A change that is only the credit gets the commit message `chore: update structured data` and a PR body about structured data.

## Steps

1. **Map the surfaces.** Find where the project emits its JSON-LD `WebSite` node and its `/llms.txt` (a static file, a route handler or a generator), the project's own rules for each, and the client's name as the site states it. Done when each surface has a file and line, or is confirmed absent.
2. **Confirm the credit.** Guess the agency from the project: README, git remote owner, `package.json` author, deploy team. Ask the user in one round:
   - the agency, with your guess first, the known agencies, and "Direct (no agency)"; any other agency comes back as a name plus a URL. An argument to the skill answers this one.
   - any co-credits, "No one else" first.

   Show the sentence as your guess would make it, with the client filled in. When the answers change it, show the final sentence for a yes. Done when the user has confirmed the agency, the co-credits and the final sentence. After the run, offer to add a new agency to the table in `~/.nixfiles/modules/home/programs/claude-code/skills/site-credit/SKILL.md`.
3. **Resolve the URLs.** `curl -sI` each one and use the address it finally lands on, so no link redirects.
4. **Write it once.** One constant in the project's config home holds the builder, the agency, the co-credits and the sentence, and both surfaces read it. An existing credit is updated in place, so a re-run leaves exactly one.
   - JSON-LD: `creator` on the `WebSite` node. A project with no `WebSite` node gets one (`name`, `url`, `creator`) through its existing head or JSON-LD mechanism.
   - `/llms.txt`: the sentence as a paragraph right after the `>` summary and before the first `##`. llmstxt.org keeps `##` sections for link lists; prose sits between the summary and them. A project with no `/llms.txt`: ask whether to create one, and skip that surface if not.
5. **Verify.** Run the project's check gate, then build or serve and read both surfaces from the output: the page HTML's JSON-LD carries `creator`, and `/llms.txt` carries the sentence, both naming the confirmed agency and every co-credit. Done when both read right and the gate is green.
6. **Hand over.** Report the files changed and the two URLs to check after deploy. Leave the change uncommitted for the user; a later commit or PR in this session follows [Stealth](#stealth).
