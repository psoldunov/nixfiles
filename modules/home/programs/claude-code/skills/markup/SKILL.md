---
name: markup
description: Markup.io review boards (app.markup.io/markup/… links). Read every comment thread with what its pin points at, reply with a cc, and resolve threads while staying under Markup's 429 rate limit. Use whenever a task involves Markup comments, feedback or a review round.
---

# Markup.io review boards

A Markup board shows a site inside a proxied iframe, with numbered comment threads in the sidebar, grouped by page URL. The board id is the UUID in `https://app.markup.io/markup/<projectId>`. Drive it with a Playwright MCP that is signed in to Markup (for Almost Always work, `playwright-almost-always`). The snippets live in `snippets/`, and selectors and endpoints are in [`reference/dom.md`](reference/dom.md). Known boards and their mention handles are in [`reference/boards.md`](reference/boards.md).

## Request budget

Markup answers **HTTP 429** after a burst, and the block lasts minutes. Every action has a price, so spend requests like money:

| Action | Cost |
| --- | --- |
| Board load (`page.goto` the board) | ~15 API calls |
| Opening a thread | the iframe loads the commented page through the proxy: dozens of requests |
| Resolving a thread from the list | 1 `PATCH /api/v1/thread/resolve` |
| Posting a reply | 1 request, plus the thread open before it |
| Screenshots and attachments (`media.markup.io`) | none against the board; plain CDN files, fetch them with `curl` |

- Load the board **once per batch** and stay in the app: go back with the back button, never with a reload.
- Read everything from the single thread-list response the board load fetches (`read-threads.js`). Nothing about a thread needs the thread opened.
- Resolve from the list rows, never from inside a thread.
- Space writes at least 4 seconds apart, and **stop on the first 429**. Wait 15 minutes, then retry once. Never retry in a loop.

## Running a snippet

Each `.js` snippet is one `async (page) => { … }` function with an `ARGS` object at its top. Copy it to `<workspace>/.context/markup/`, fill `ARGS` in the copy, and run it with `browser_run_code_unsafe` and `filename` set to the copy's absolute path. The tool wraps the file as `await (<file>)(page)`, so the file must stay a single function expression with no trailing semicolon. `require` and `fs` are unavailable inside it: return text, or stash data on `window` and save it with `browser_evaluate` and `filename`.

## Steps

### 1. Read the board

1. Run `snippets/read-threads.js` with `ARGS.projectId` filled. It loads the board once, keeps the raw threads on `window.__markupThreads`, and returns one line per thread.
2. Save the raw threads before any other navigation, because the next page load wipes `window`: `browser_evaluate` with `function: () => JSON.stringify(window.__markupThreads)` and `filename: <workspace>/.context/markup/threads.json`.

Done when the first line reads `total=N returned=N` with both numbers equal. If `returned` is lower, the board has more than 75 active threads: scroll the sidebar to the end so the app fetches the next page, then capture again.

Results larger than a few KB get cut in this environment. Keep every snippet return compact and send bulk to files, as above.

### 2. See what each pin points at

Run `python3 snippets/summarize.py <workspace>/.context/markup/threads.json <workspace>/.context/markup`. For each thread it writes:

- `summary.txt`: number, page path, the pinned element's CSS path, the pin position, every message with its links and attachment URLs.
- `shots/a<N>.png`: the reviewer's screenshot with a red ring on the pin and `#N` stamped in the corner.
- `grid-<N>.png`: 2×2 contact sheets of those, named after their first thread.

Read `summary.txt` in chunks (`Read` with `limit`), then open every grid and look at it. A message like "Investors?" or "2 caught" means nothing without its pin. "Pinned to a missing/hidden element" means the page changed after the comment, so find the spot on the live page.

Done when every thread has a known target (a page and a specific element or copy) or is marked unclear.

### 3. Triage

The default, unless the user sets other rules:

- **Clear**: the comment names the change, or the pin plus a quoted replacement makes it obvious. Apply it.
- **Unclear**: a question, a judgement call, a fact you can't check, or a change to privacy, legal or compliance claims. Reply with the question, and leave the thread open.
- Replies are written for a client: run the `humanizer` skill on each before posting. The format is the message, a blank line, then `cc @<Full Name>` (a real mention, see step 4).
- Apply the changes the way the project does them (CMS content, code, assets). To map a pin to a CMS field, dump the content to JSON and search it with `snippets/find-in-json.py <dump.json> '<regex>'`.

### 4. Reply

Fill `ARGS` in `snippets/reply.js` (thread numbers, paragraphs, the mention to type and the full name it must resolve to) and run it once for the whole batch. For each reply it opens the thread from the list, checks the header shows the right number, types the paragraphs with Shift+Enter between them, picks the mention, posts, and goes back to the list.

Open a thread by clicking its row in the list. Changing only the URL hash (`page.goto(board + '#thread/<id>')` on an open board) does **not** switch threads, and the reply lands in whichever thread was already open. That mistake once filed four replies under one thread and pinged the client four times.

Done when a fresh `read-threads.js` run (one board load) shows each reply in its intended thread. A misfiled reply is the user's call to delete: tell them which thread holds it.

### 5. Resolve

Resolve a thread only once its change is live where the reviewer looks (for example, the staging deploy has finished and the page shows it). Leave questions open.

Fill `ARGS.numbers` in `snippets/resolve.js` and run it. It loads the board once, hovers each row, clicks the row's own resolve button 4 seconds apart, stops on a 429, and returns the numbers still open.

Done when the `still open` list holds exactly the threads you meant to leave open.
