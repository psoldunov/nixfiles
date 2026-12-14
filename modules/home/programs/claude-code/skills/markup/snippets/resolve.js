/**
 * Resolves Markup threads from the list view after a single board load: hovers
 * each row and clicks the row's own resolve button, which costs one
 * `PATCH /api/v1/thread/resolve` and never opens the thread or its iframe.
 *
 * Fill `ARGS` before running:
 * - `projectId`: the UUID from `app.markup.io/markup/<projectId>`.
 * - `numbers`: the thread numbers to resolve.
 * - `spacingMs`: the pause between resolves; 4000 has stayed under the limit.
 *
 * Stops at the first HTTP 429.
 *
 * @param {import('playwright').Page} page - The Playwright page of the signed-in browser.
 * @returns {Promise<string>} One line per thread with the status of its request, then the numbers still open.
 */
async (page) => {
	const ARGS = { projectId: 'PROJECT_ID', numbers: [], spacingMs: 4000 };
	let throttled = false;
	let calls = [];

	/**
	 * Records Markup API calls and flags a throttled one.
	 *
	 * @param {import('playwright').Response} response - Any response the page receives.
	 */
	function track(response) {
		if (!response.url().includes('api.markup.io')) return;
		calls.push(`${response.request().method()} ${response.status()} ${new URL(response.url()).pathname}`);
		if (response.status() === 429) throttled = true;
	}

	/**
	 * Finds the list row whose number badge reads `number`.
	 *
	 * @param {number} number - The thread number.
	 * @returns {Promise<import('playwright').Locator | null>} The row container, or null.
	 */
	async function findRow(number) {
		const rows = page.locator('.thread-list-item-container');
		const count = await rows.count();
		for (let i = 0; i < count; i++) {
			const badge = (await rows.nth(i).locator('.thread-list-item-content').first().innerText())
				.trim()
				.split('\n')[0]
				.trim();
			if (badge === String(number)) return rows.nth(i);
		}
		return null;
	}

	await page.goto(`https://app.markup.io/markup/${ARGS.projectId}?view_mode=Desktop`);
	await page.waitForTimeout(5000);
	page.on('response', track);
	const results = [];
	try {
		for (const number of ARGS.numbers) {
			if (throttled) {
				results.push(`STOP: 429 before #${number}. Wait 15 minutes.`);
				break;
			}
			const row = await findRow(number);
			if (!row) {
				results.push(`#${number}: not in the active list`);
				continue;
			}
			await row.scrollIntoViewIfNeeded();
			await row.hover();
			await page.waitForTimeout(300);
			calls = [];
			await row.locator('.resolve-button').first().click();
			await page.waitForTimeout(ARGS.spacingMs);
			results.push(`#${number}: ${calls.filter((c) => c.includes('/thread/')).join(', ') || 'no request seen'}`);
		}
	} finally {
		page.off('response', track);
	}
	const open = await page.evaluate(() =>
		[...document.querySelectorAll('.thread-list-item-container .thread-list-item-content')]
			.map((e) => e.innerText.trim().split('\n')[0].trim())
			.join(','),
	);
	return [...results, `still open: ${open}`].join('\n');
}
