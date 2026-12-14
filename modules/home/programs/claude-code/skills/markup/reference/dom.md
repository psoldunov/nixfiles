# Markup DOM and API map

Observed on app.markup.io in December 2026. Reach for this when a snippet stops matching the page. Markup ships UI changes, so confirm a selector with one `browser_evaluate` before you build on it.

## Layout

- **Sidebar list**: `.thread-list`, holding `.thread-list-group` per page URL (header `.thread-list-item-group-header-label`). Each thread is a `.thread-list-item-container` > `.thread-list-item-content`, and the content's first text line is the thread number. Each row carries its own `.resolve-button`.
- **Thread detail**: opens in the same sidebar. The header holds the back button `.thread-list-item-back-button`, the number `.thread-label`, a `…` menu and the resolve toggle `.resolve-button.resolve-button--unresolved`. The footer pager reads `N of M`.
- **The list stays in the DOM, hidden, while a thread is open**, so every message exists twice. Scope every locator with `:visible`, or you will act on the hidden copy (Playwright reports a strict-mode violation).
- **Reply editor**: Quill, `.ql-editor:visible`. Enter picks the highlighted mention, so use Shift+Enter for line breaks. A blank editor has class `ql-blank`.
- **Mentions**: type `@` plus a few letters. The list is `.ql-mention-list-item` (`.selected` is highlighted), and a picked mention becomes `.ql-message-tag` with `data-id` (user id) and `title` (email). Typing `1. ` at a line start turns the line into a numbered list.
- **Post**: `getByRole('button', { name: 'Post' })`.
- **A message**: `.thread-list-item.reply[data-message-id="<id>"]`. Hovering shows `.message-toolbar-more-dropdown__button`, whose menu holds `.dropdown-option-content` items `Edit`, `Copy link` and `Delete`. Delete opens an inline confirm, `.inline-confirm` with a `Discard` button (`.button--variant-danger`). Clicking that confirm from automation timed out the one time it was tried, so deleting is unverified: ask the user to delete a stray message by hand.
- **Header tabs**: `N Active` and `N Resolved`. Reading resolved threads means clicking the Resolved tab, which fetches the list with `resolved=1` (unverified).

## Navigation

- `page.goto(board)` with no hash is a full board load.
- With the board already open, `page.goto(board + '#thread/<id>')` changes only the hash: the URL updates, but the open thread may not. Click rows instead.
- Clicking a row sets `location.hash` to `#thread/<threadId>`, and the iframe navigates to that thread's page through the `*.p.markup.io` proxy. That navigation is the expensive part of opening a thread.

## API (`https://api.markup.io/api/v1`)

The app authenticates its own calls, so read them by capturing responses (`page.waitForResponse`) instead of calling the API yourself.

| Call | When | Notes |
| --- | --- | --- |
| `GET /project/<id>/thread?resolved=0&order=page&offset=0&limit=75&viewMode=desktop` | board load | `{ data: { threads, total, offset, allTotals } }` |
| `PATCH /thread/resolve` | resolve button | one call per thread |
| `POST /proxy-host/host` | each thread open | the iframe proxy |
| `POST /last-seen-at` | thread open | read receipts |
| `GET /project/<id>`, `/me`, `/tag/project/<id>`, `/review-cycles` … | board load | about 15 calls in total |

## Thread object (fields worth reading)

- `number`, `id`, `resolved`, `originalUrl` (the commented page).
- `messages[]`: `message` (plain text, long URLs shown truncated), `messageJson.ops[].attributes.link` (full URLs), `attachments[].url` (public `media.markup.io` files), `user.name` (reviewers are often guests: `guest: true`, `email: null`).
- `elements[].path`: CSS path of the pinned element on the reviewer's page. It goes stale when the page changes, and the list then says "pinned to a missing/hidden element".
- `viewportXPercentage`, `viewportYPercentage`: the pin as a fraction of the screenshot.
- `screenshot.url`, `.width`, `.height`: the reviewer's viewport at comment time, a public PNG.
- `browserContext`: the reviewer's browser, OS and viewport size.
