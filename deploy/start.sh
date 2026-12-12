#!/bin/sh
set -eu

case "${PORT:-10000}" in
    ''|*[!0-9]*) echo 'Invalid web server port.' >&2; exit 1 ;;
esac
sed -i "s/^Listen 80$/Listen ${PORT:-10000}/" /etc/apache2/ports.conf
sed -i "s/\*:10000>/*:${PORT:-10000}>/" /etc/apache2/sites-available/000-default.conf

# Safe to repeat after a cold start: no seed, reset, or record deletion.
if [ "${ERRANDLY_INITIALIZE_SCHEMA:-1}" = '1' ]; then
    php /var/www/html/api/setup.php --existing-database
fi

# Explicit presentation-only provisioning; hashes are private environment data.
# The initializer refuses unrelated accounts and never resets existing fixtures.
if [ -n "${ERRANDLY_PRESENTATION_ACCOUNTS:-}" ]; then
    php /var/www/html/api/presentation_seed.php
fi

exec apache2-foreground
