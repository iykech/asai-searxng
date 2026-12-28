# ASAI SearXNG

A self-hosted SearXNG service intended to provide web-search results to Agent Smart AI (ASAI).

## What it does

SearXNG queries configured search engines and returns aggregated results. ASAI can request machine-readable JSON and pass results to its research workflows. It is a search layer; it does not verify business details or guarantee that every result is available.

## Files

- `Dockerfile` builds on the official `searxng/searxng` image and installs the ASAI settings.
- `settings.yml` retains upstream defaults and enables JSON responses.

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
