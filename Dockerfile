FROM wordpress:php8.3-apache

RUN command -v curl || (apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*)

HEALTHCHECK --interval=15s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -fsS --max-time 4 -o /dev/null http://127.0.0.1:80/wp-login.php || exit 1
