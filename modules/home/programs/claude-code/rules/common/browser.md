# Browser Work

A **visual review** is any look at a rendered page: a screenshot, a layout or
responsive check, a before-and-after of a UI change, a QA pass over a running
app. Run every visual review through the `agent-browser` CLI.

1. Load its guide, which matches the installed version, before the first
   command: `agent-browser skills get core`. `--full` adds the command
   reference; `agent-browser skills get dogfood` covers exploratory QA.
2. Give `screenshot` an absolute path. A relative path is ignored, and the
   image lands in `~/.agent-browser/tmp/screenshots/`.
3. Open every screenshot you take and look at it before you judge the page.

The Playwright MCP servers cover what agent-browser does not:

- `playwright-swiss-cheese` and `playwright-almost-always` drive the user's
  signed-in Chrome profiles. Use them for pages behind those sign-ins, such as
  the UniFi console.
- The headless `playwright` server is the fallback when `agent-browser` is
  missing or fails on a page. Say which one you used.

Skills that ship their own Playwright scripts (`jury`, `awwwards`, `unslop`)
and a project's own Playwright test suite keep running Playwright.
