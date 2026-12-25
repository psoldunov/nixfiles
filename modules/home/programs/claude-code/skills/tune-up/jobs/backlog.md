# backlog

Close as many open pull requests and issues as possible without losing anything important. Code is cheap to write again, and a closed item can be reopened, so lean toward closing. Nothing is closed before the user approves in step 4.

## 1. Fetch once

Check your access: `gh repo view --json viewerPermission` must say `TRIAGE` or higher to close anything. With less, stop after step 4 and hand over the prepared list.

Then download everything to the scratch folder, and let reviewers work from those files. GraphQL returns 100 items a page with body, labels, comments, reviews, timeline events, linked items and changed files, where REST needs several requests per item. Fetch every open issue and PR in full, titles and closing notes of the closed ones, and the commits of the last months. Follow the pagination of long threads, and check the `rateLimit` field as you go.

Done when the number of files matches the number of open items.

## 2. Set aside

Leave alone anything a **maintainer** touched in the last 7 days: a comment, review, label, commit or edit by somebody with write access. Bots don't count. Also leave anything opened in the last 7 days, pinned items, open security reports, and anything labelled to stay open.

## 3. Review

Every other item gets a reviewer that reads all of it, about 30 agents at a time or fewer if the machine or harness allows less. The reviewer checks it against the current code, recent commits and closed items, and returns a verdict with evidence:

- **Fixed**: name the commit or the code that does it now.
- **Duplicate**: link the one that stays, the item with the better discussion.
- **Stale**: the code it is about is gone, or it waits on an answer that never came.
- **Out of scope**: name the documented decision or the project's stated purpose.
- **Too small to matter**.
- **Not actionable**: a question that was answered, a discussion or a shared result with nothing left to do.
- **Keep**: a real problem or a wanted feature. Say what it needs next.

Each closing verdict carries a confidence and a one or two sentence comment for the author. A PR that contains a good idea in stale code closes with a link to an issue that keeps the idea.

Challengers take the uncertain ones and a random tenth of the rest, and try to show that closing loses something. When they succeed more than now and then, review that whole category again.

## 4. Ask

Show the user, then stop and wait:

- totals per verdict, for issues and PRs;
- 20 examples with links, the least certain ones included;
- 3 sample comments.

## 5. Close

After the yes, take each item in turn:

1. Fetch it again. New activity since step 1 takes it off the list.
2. Post the comment: the reason, that this was an automated pass, and that you will reopen it if you got it wrong.
3. Close it, issues as `completed` or `not planned` to match the reason.

GitHub allows about 80 writes a minute and 500 an hour. A comment and a close are two writes, so stay under 200 items an hour, one after another, and wait as long as the response says when it refuses. Keep a log of what was closed, so an interrupted run can go on and a mistaken one can be undone.

## 6. Report

Closed per verdict, skipped for new activity, still open. Then the open items to look at first, at most ten, each with the reason.
