FROM searxng/searxng:latest

# Apply the ASAI-specific SearXNG configuration.
COPY settings.yml /etc/searxng/settings.yml
