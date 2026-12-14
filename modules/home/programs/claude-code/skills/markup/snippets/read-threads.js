/**
 * Loads a Markup board once and captures the active-thread list the app fetches
 * on load. Keeps the raw threads on `window.__markupThreads` so a following
 * `browser_evaluate` can save them to a file.
 *
 * Set `ARGS.projectId` to the UUID from `app.markup.io/markup/<projectId>`.
 *
 * @param {import('playwright').Page} page - The Playwright page of the signed-in browser.
 * @returns {Promise<string>} `total=N returned=N`, then one line per thread; or a stop message on an HTTP error.
 */
async (page) => {
	const ARGS = { projectId: 'PROJECT_ID' };
	const threadList = new RegExp(`/project/${ARGS.projectId}/thread\\?resolved=0`);
	const [response] = await Promise.all([
		page.waitForResponse((r) => threadList.test(r.url()), { timeout: 45000 }),
		page.goto(`https://app.markup.io/markup/${ARGS.projectId}?view_mode=Desktop`),
	]);
	if (!response.ok()) {
		return `STOP: HTTP ${response.status()} on the thread list. On 429 wait 15 minutes before any other Markup request.`;
	}
	const { data } = await response.json();
	await page.evaluate((threads) => {
		window.__markupThreads = threads;
	}, data.threads);
	const lines = [...data.threads]
		.sort((a, b) => a.number - b.number)
		.map((t) => {
			const path = new URL(t.originalUrl).pathname;
			const first = t.messages[0]?.message.replace(/\s+/g, ' ').slice(0, 60) ?? '';
			const replies = t.messages.length - 1;
			return `#${t.number} ${path} ${replies ? `(+${replies})` : ''} ${first}`;
		});
	return [`total=${data.total} returned=${data.threads.length}`, ...lines].join('\n');
}
