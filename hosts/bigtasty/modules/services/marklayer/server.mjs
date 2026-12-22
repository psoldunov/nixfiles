/**
 * @file Serves the built MarkLayer worker from Miniflare, the runtime behind
 * `wrangler dev`, with its database, files and rooms on disk under `DATA_DIR`.
 *
 * It starts Miniflare itself, because `wrangler dev` lets a worker reach
 * private addresses. MarkLayer fetches any URL a visitor types and checks only
 * the URL's text, so a public name that resolves to a LAN address would open
 * LAN-only services to strangers. `PUBLIC_INTERNET` refuses those connections
 * after DNS resolution. Its `network` option exists only in Miniflare's own API.
 */
import { globSync } from 'node:fs'
import path from 'node:path'
import { convertV4MiniflareOptions, Miniflare } from 'miniflare'
import { unstable_getMiniflareWorkerOptions } from 'wrangler'

const { APP_ORIGIN, DATA_DIR, MAIL_FROM, RESEND_API_KEY, WORKER_CONFIG } = process.env

/**
 * The gate worker every outbound request of MarkLayer goes through, each
 * redirect hop included. Its only way out reaches public addresses, and only
 * ports 80 and 443: the home router also answers on its public address, and
 * strangers have no business with its other ports.
 */
const PUBLIC_INTERNET = {
  name: 'public-internet',
  compatibilityDate: '2025-03-01',
  modules: true,
  script: `export default {
    fetch(request, env) {
      if (new URL(request.url).port) return new Response('Only ports 80 and 443 are allowed.', { status: 403 })
      return env.INTERNET.fetch(request, { redirect: 'manual' })
    },
  }`,
  serviceBindings: { INTERNET: { network: { allow: ['public'], tlsOptions: { trustBrowserCas: true } } } },
}

/** The hourly demo-board reset, as written in upstream's wrangler.jsonc. */
const HOURLY_CRON = '0 * * * *'

/** The daily sweep of expired boards, uploads and sessions, as written in upstream's wrangler.jsonc. */
const RETENTION_CRON = '0 3 * * *'

/** The UTC hour `RETENTION_CRON` names. */
const RETENTION_HOUR = 3

const HOUR_MS = 60 * 60 * 1000

/**
 * Lists the worker's compiled modules, entry point first.
 *
 * @param {string} main - Path of the built entry module.
 * @param {{ type: string, include: string[] }[]} rules - Which files count as which module type.
 * @returns {{ rootPath: string, modules: { type: string, path: string }[] }} Miniflare's module options.
 */
function builtModules(main, rules) {
  const rootPath = path.dirname(main)
  const entry = path.basename(main)
  const others = rules.flatMap(({ type, include }) =>
    globSync(include, { cwd: rootPath })
      .filter((file) => file !== entry)
      .map((file) => ({ type, path: file })),
  )
  return { rootPath, modules: [{ type: 'ESModule', path: entry }, ...others] }
}

/**
 * Builds the Miniflare options for the worker, with this host's settings over upstream's.
 *
 * @returns {import('miniflare').MiniflareOptions} Options for `new Miniflare`.
 */
function miniflareOptions() {
  const { workerOptions, main, externalWorkers } = unstable_getMiniflareWorkerOptions(WORKER_CONFIG)
  const { modulesRules, ...worker } = workerOptions
  return convertV4MiniflareOptions({
    host: '0.0.0.0',
    port: 8787,
    cf: false,
    telemetry: { enabled: false },
    unsafeLocalExplorer: false,
    unsafeTriggerHandlers: false,
    resourcePersistencePath: path.join(DATA_DIR, 'v3'),
    workers: [
      {
        ...worker,
        ...builtModules(main, modulesRules),
        outboundService: PUBLIC_INTERNET.name,
        bindings: { ...worker.bindings, APP_ORIGIN, MAIL_FROM, RESEND_API_KEY, MAIL_PROVIDER: 'resend' },
      },
      PUBLIC_INTERNET,
      ...externalWorkers,
    ],
  })
}

/**
 * Runs the worker's scheduled jobs at the top of every hour. Miniflare records
 * cron triggers and never fires them. A failed job is logged and the next hour
 * tries again.
 *
 * @param {Miniflare} mf - The running instance.
 */
function scheduleCrons(mf) {
  setTimeout(async () => {
    scheduleCrons(mf)
    const crons = new Date().getUTCHours() === RETENTION_HOUR ? [HOURLY_CRON, RETENTION_CRON] : [HOURLY_CRON]
    for (const cron of crons) {
      try {
        const worker = await mf.getWorker()
        const { outcome } = await worker.scheduled({ cron })
        if (outcome !== 'ok') throw new Error(`the worker reported "${outcome}"`)
      } catch (error) {
        console.error(`Scheduled job "${cron}" failed:`, error)
      }
    }
  }, HOUR_MS - (Date.now() % HOUR_MS))
}

const missing = ['APP_ORIGIN', 'DATA_DIR', 'MAIL_FROM', 'RESEND_API_KEY', 'WORKER_CONFIG'].filter(
  (name) => !process.env[name],
)
if (missing.length > 0) throw new Error(`Missing environment variables: ${missing.join(', ')}`)

const mf = new Miniflare(miniflareOptions())
await mf.ready
scheduleCrons(mf)
console.log(`MarkLayer is serving ${APP_ORIGIN}`)
