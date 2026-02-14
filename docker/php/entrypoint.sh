#!/usr/bin/env sh
set -e

cd /var/www/html

if [ ! -f .env ]; then
  cp .env.example .env
fi

# Host bind mounts may carry stale bootstrap cache built with different Composer deps.
rm -f bootstrap/cache/*.php

php artisan key:generate --force >/dev/null 2>&1 || true
php artisan config:clear >/dev/null 2>&1 || true

# Wait for MySQL before migrations.
until php -r "new PDO('mysql:host=' . getenv('DB_HOST') . ';port=' . getenv('DB_PORT') . ';dbname=' . getenv('DB_DATABASE'), getenv('DB_USERNAME'), getenv('DB_PASSWORD'));" >/dev/null 2>&1; do
  echo "Waiting for MySQL..."
  sleep 2
done

php artisan migrate --force

exec "$@"
