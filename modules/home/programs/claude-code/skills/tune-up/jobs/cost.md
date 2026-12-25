# cost

Run the win loop on everything that costs money or makes users wait. PR label: `COST WINS`.

## Baseline

Find out what the project pays for: hosting, database, storage, bandwidth, logs, third-party and model APIs. Read bills and usage through the providers' CLIs, APIs or MCP servers where you have access. For what you can't reach, ask the user at once and in one message, listing the exact pages or numbers you need, and work on the rest meanwhile.

Done when each paid service has a monthly amount and the thing that drives it, or is listed as unknown.

## Where to hunt

- **Database**: the same query several times in one request, a query per item, columns and rows nobody uses, missing indexes, polling.
- **Caches**: answers that rarely change and are computed each time, pages that could be static, assets without long-lived cache headers.
- **Payloads**: responses and bundles with fields and code the client never reads, uncompressed or oversized images.
- **Logs and telemetry**: noisy lines, full payloads in logs, sampling at 100%, retention nobody needs.
- **Jobs**: schedules that run when nobody needs the result, retries without a limit, previews and test environments left running.
- **Model calls**: a large model on a small task, prompts that miss the cache, the same call made twice.

The challenger also checks what a cache or a dropped log would break: stale data for whom, and which incident would be harder to investigate.

## Gates

A PR that touches billing, auth, migrations or deletes data waits for the user even when it looks trivial. Mark it `WAITS FOR YOU` under the label.

Put the saving in the PR as money or time per month, with the arithmetic: `2.1M queries a day → 300k, about $140 of the $210 database bill`.

When ideas run out, ask a fresh agent one narrow question, such as "how else can we cut database trips?", and go again until the loop is dry.
