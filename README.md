# ASAI SearXNG

A self-hosted SearXNG service intended to provide web-search results to Agent Smart AI (ASAI).

## What it does

SearXNG queries configured search engines and returns aggregated results. ASAI can request machine-readable JSON and pass results to its research workflows. It is a search layer; it does not verify business details or guarantee that every result is available.

## Files

- `Dockerfile` builds on the official `searxng/searxng` image and installs the ASAI settings (including `limiter.toml`, so the botdetection loader stops warning about a missing config at boot).
- `settings.yml` retains upstream defaults, enables JSON responses, and carries the ASAI engine fixes (see below).
- `limiter.toml` satisfies the botdetection loader while the limiter stays disabled.

## Engine health fixes (LEAD-CHANNEL-SELF-HEAL-021339)

The deployment log showed four problems, all addressed in `settings.yml` / `limiter.toml`:

1. **wikipedia / wikidata / openstreetmap refused to register** — SearXNG requires `general.contact_url` (the `SEARXNG_CONTACT_URL` env var) before it loads those engines. It is now set to `https://app.agentsmart.online`; the three engines register again.
2. **"searx.engines.duckduckgo: engine timeout"** — the upstream 3-second engine timeout is too tight for a Render egress IP. The global `outgoing.request_timeout` is now 6s and the duckduckgo engine 8s, so slower upstream answers land instead of dying at the deadline. Google CSE throttling ("unusual traffic", `suspended_time=180`) is SearXNG's own suspension and self-heals after the window.
3. **ahmia / torch "can't register engine"** — the onion engines cannot load in this container and are useless for B2B web search; they are disabled explicitly so the boot log stops reporting dead engines.
4. **"missing config file: /etc/searxng/limiter.toml"** — the image now ships a minimal `limiter.toml`.

Plus request-level auto-heal (LEAD-CHANNEL-SELF-HEAL-021341): every upstream engine call retries once and retries on transient HTTP errors (`outgoing.retries: 1` + `retry_on_http_error`), and a timed-out engine rejoins rotation after 10 minutes instead of the upstream 1 hour (`search.suspended_times.SearxEngineTimeoutException: 600`) — one slow upstream blip no longer blanks an engine for an hour.

## Activate on Render (required after these commits)

The running instance can lag the repo: as long as `wikipedia`/`wikidata`/`openstreetmap` never appear in JSON search results, the service is still on the pre-fix image. Deploy it:

1. Render dashboard → the `asai-searxng` service → **Manual Deploy → Deploy latest commit** (or enable **Auto-Deploy = Yes** for the `main` branch so future pushes ship on their own).
2. Confirm the fix took: `https://asai-searxng.onrender.com/search?q=Lagos&format=json` should return results from more engines than `google cse` (e.g. `duckduckgo`, `wikipedia`, `wikidata`) and `unresponsive_engines` should shrink.

## Keep the free instance warm (Render)

Render's free tier spins the service down after ~15 minutes of idle traffic, and a cold boot takes ~10s — the first search after a quiet stretch can die in a client timeout. Two mitigations ship:

- The ASAI app retries one paused attempt when a SearXNG query times out (the first attempt wakes the instance, the second collects the answer).
- **Operator step:** schedule a keep-warm ping — a cron-job.org job that GETs `https://asai-searxng.onrender.com/healthz` every 10 minutes (every 10 minutes, request timeout 30s). The cron-job.org API key was rate-limited when this shipped, so create the job from the dashboard: Create cron job → URL `https://asai-searxng.onrender.com/healthz` → schedule "every 10 minutes".

## Run locally with Docker

Generate a secret:

```bash
openssl rand -hex 32
```

Build and run (replace the example secret):

```bash
docker build -t asai-searxng .
docker run -d --name asai-searxng -p 8080:8080 -e SEARXNG_SECRET='REPLACE_WITH_A_LONG_RANDOM_SECRET' asai-searxng
```

Open `http://localhost:8080`.

## JSON search API

```bash
curl --get 'http://localhost:8080/search' --data-urlencode 'q=small business logistics Nigeria' --data-urlencode 'format=json'
```

The `json` format is enabled in `settings.yml`. If it is removed, JSON requests will be rejected.

## Hosting and security

- Set `SEARXNG_SECRET` to a long random value in the hosting provider's secret/environment settings. Never commit it.
- Route traffic to the container's listening port (`8080` by default). If the host requires a different port, configure `SEARXNG_PORT` and the platform service port to match.
- Use HTTPS for public traffic.
- Put authentication in front of the service (for example, an authenticated reverse proxy or ASAI backend proxy). The SearXNG secret key is not API authentication.
- This initial configuration disables the request limiter because Valkey has not been included. Do not operate an unrestricted public instance; configure Valkey and enable the limiter before public production use.
- Engine availability, rate limits, and result quality vary.
- Pin a tested image version or digest for production instead of relying indefinitely on `latest`.

## Official documentation

- [Container installation](https://docs.searxng.org/admin/installation-docker.html)
- [Configuration](https://docs.searxng.org/admin/installation-searxng.html)
- [Search API](https://docs.searxng.org/dev/search_api.html)
