# Built by marklayer-image (./default.nix) with the patched MarkLayer source as
# the context and server.mjs copied into its root.
FROM oven/bun:1.4.2-slim AS bun

FROM node:24-slim AS build
COPY --from=bun /usr/local/bin/bun /usr/local/bin/bun
RUN ln -s bun /usr/local/bin/bunx
ENV CI=1 TURBO_TELEMETRY_DISABLED=1 ASTRO_TELEMETRY_DISABLED=1 WRANGLER_SEND_METRICS=false
WORKDIR /src
COPY . .
RUN bun install --frozen-lockfile
RUN bunx turbo run build --filter=@marklayer/worker

FROM node:24-slim
WORKDIR /app
# The wrangler version the source is locked to; it pins its own Miniflare and
# workerd. npm waits 5 minutes on a stalled download by default; 20 seconds
# makes it retry instead.
COPY --from=build /src/node_modules/wrangler/package.json /tmp/wrangler.json
RUN npm install --no-fund --no-audit --fetch-timeout=20000 --fetch-retries=5 \
    "wrangler@$(node -p 'require("/tmp/wrangler.json").version')" \
  && mkdir /data && chown node:node /data
# workerd reads the system's certificate authorities; the slim image has none.
RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates \
  && rm -r /var/lib/apt/lists/*
COPY --from=build /src/apps/worker/public ./public
COPY --from=build /src/apps/worker/migrations ./migrations
COPY server.mjs .
USER node
ENV CI=1 WRANGLER_SEND_METRICS=false DATA_DIR=/data WORKER_CONFIG=/app/public/marklayer_worker/wrangler.json
VOLUME /data
EXPOSE 8787
# Migrations first: wrangler and server.mjs share the same on-disk database.
CMD ["sh", "-c", "npx wrangler d1 migrations apply marklayer --local --persist-to \"$DATA_DIR\" --config \"$WORKER_CONFIG\" && exec node server.mjs"]
