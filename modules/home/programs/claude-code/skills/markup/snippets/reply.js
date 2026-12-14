/**
 * Posts a batch of replies to Markup threads from a single board load. For each
 * reply it opens the thread by clicking its list row, checks the header shows
 * the expected number, types the paragraphs (Shift+Enter between them), adds
 * the mention, posts, and returns to the list with the back button.
 *
 * Fill `ARGS` before running:
 * - `projectId`: the UUID from `app.markup.io/markup/<projectId>`.
 * - `mention`: `{ type, expect }`, where `type` is what to type (`'@Tyl'`) and
 *   `expect` the full name the picked mention must show (`'Tyler Leonard'`);
 *   `null` for no mention.
 * - `replies`: `[{ number, paragraphs }]`, the thread number and the reply as
 *   an array of paragraphs.
 * - `spacingMs`: the pause between replies.
 *
 * Stops at the first HTTP 429, wrong thread, or missing mention, and never
 * posts a reply it could not verify.
 *
 * @param {import('playwright').Page} page - The Playwright page of the signed-in browser.
 * @returns {Promise<string>} One line per reply: posted, skipped, or the reason it stopped.
 */
async (page) => {
	const ARGS = {
		projectId: 'PROJECT_ID',
		mention: { type: '@Tyl', expect: 'Tyler Leonard' },
		replies: [{ number: 0, paragraphs: ['Reply text.'] }],
		spacingMs: 5000,
	};
	let throttled = false;

	/**
	 * Flags a throttled Markup response.
	 *
	 * @param {import('playwright').Response} response - Any response the page receives.
	 */
	function watchForThrottle(response) {
		if (response.status() === 429 && response.url().includes('markup.io')) throttled = true;
	}

	/**
	 * Finds the visible list row whose number badge reads `number`.
	 *
	 * @param {number} number - The thread number.
	 * @returns {Promise<import('playwright').Locator | null>} The row's content element, or null.
	 */
	async function findRow(number) {
		const rows = page.locator('.thread-list-item-content:visible');
		const count = await rows.count();
		for (let i = 0; i < count; i++) {
			const badge = (await rows.nth(i).innerText()).trim().split('\n')[0].trim();
			if (badge === String(number)) return rows.nth(i);
		}
		return null;
	}

	/**
	 * Empties the reply editor so an unverified draft is never posted.
	 *
	 * @param {import('playwright').Locator} editor - The visible Quill editor.
	 */
	async function clearEditor(editor) {
		await editor.click();
		await page.keyboard.press('Control+A');
		await page.keyboard.press('Backspace');
	}

	page.on('response', watchForThrottle);
	const results = [];
	try {
		await page.goto(`https://app.markup.io/markup/${ARGS.projectId}?view_mode=Desktop`);
		await page.waitForTimeout(5000);
		for (const reply of ARGS.replies) {
			if (throttled) {
				results.push(`STOP: 429 before #${reply.number}. Wait 15 minutes.`);
				break;
			}
			const row = await findRow(reply.number);
			if (!row) {
				results.push(`#${reply.number}: not in the active list (resolved, or its page group is collapsed)`);
				continue;
			}
			await row.scrollIntoViewIfNeeded();
			await row.click();
			await page.waitForTimeout(2000);
			const opened = (await page.locator('.thread-label:visible').first().innerText()).trim();
			if (opened !== String(reply.number)) {
				results.push(`STOP: opened #${opened}, expected #${reply.number}`);
				break;
			}
			const editor = page.locator('.ql-editor:visible').first();
			await editor.click();
			for (const [index, paragraph] of reply.paragraphs.entries()) {
				if (index > 0) await page.keyboard.press('Shift+Enter');
				await page.keyboard.type(paragraph, { delay: 3 });
			}
			if (ARGS.mention) {
				await page.keyboard.press('Shift+Enter');
				await page.keyboard.press('Shift+Enter');
				await page.keyboard.type(`cc ${ARGS.mention.type}`, { delay: 80 });
				await page.waitForTimeout(1500);
				await page.keyboard.press('Enter');
				await page.waitForTimeout(500);
				const tagged = await editor.locator('.ql-message-tag', { hasText: ARGS.mention.expect }).count();
				if (!tagged) {
					await clearEditor(editor);
					results.push(`STOP: #${reply.number} mention did not resolve to ${ARGS.mention.expect}; draft cleared`);
					break;
				}
			}
			const stillOpen = (await page.locator('.thread-label:visible').first().innerText()).trim();
			if (stillOpen !== String(reply.number)) {
				await clearEditor(editor);
				results.push(`STOP: thread changed to #${stillOpen} while typing; draft cleared`);
				break;
			}
			await page.getByRole('button', { name: 'Post' }).first().click();
			await page.waitForTimeout(2500);
			results.push(`#${reply.number}: posted`);
			await page.locator('.thread-list-item-back-button:visible').first().click();
			await page.waitForTimeout(ARGS.spacingMs);
		}
	} finally {
		page.off('response', watchForThrottle);
	}
	return results.join('\n');
}
