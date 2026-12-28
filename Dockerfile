FROM searxng/searxng:latest

# Apply the ASAI-specific SearXNG configuration.
COPY settings.yml /etc/searxng/settings.yml
# The botdetection loader reads this file at startup even with the limiter
# disabled — shipping it silences the "missing config file" boot warning.
COPY limiter.toml /etc/searxng/limiter.toml
