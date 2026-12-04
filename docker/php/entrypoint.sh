#!/bin/sh
set -eu
mkdir -p /var/www/html/storage/app/private/identitas /var/www/html/storage/framework/cache /var/www/html/storage/framework/sessions /var/www/html/storage/framework/views /var/www/html/bootstrap/cache
chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache
exec "$@"
