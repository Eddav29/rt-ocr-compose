FROM node:22.14.0-bookworm-slim AS assets
WORKDIR /src
COPY package.json package-lock.json vite.config.js .npmrc ./
COPY resources ./resources
COPY public ./public
RUN npm ci && npm run build

FROM composer:2.8.12 AS dependencies
WORKDIR /src
COPY composer.json composer.lock ./
RUN composer install --no-dev --prefer-dist --no-interaction --no-progress --no-scripts --optimize-autoloader

FROM php:8.3.27-fpm-bookworm AS production
ENV TZ=Asia/Jakarta
RUN apt-get update && apt-get install -y --no-install-recommends libicu-dev libjpeg62-turbo-dev libpng-dev libwebp-dev libzip-dev libonig-dev unzip tzdata && docker-php-ext-configure gd --with-jpeg --with-webp && docker-php-ext-install bcmath exif gd intl mbstring opcache pcntl pdo_mysql zip && pecl install redis && docker-php-ext-enable redis opcache && rm -rf /var/lib/apt/lists/*
WORKDIR /var/www/html
COPY --from=dependencies /src/vendor ./vendor
COPY . .
COPY --from=assets /src/public/build ./public/build
COPY --from=docker docker/php/entrypoint.sh /usr/local/bin/rt-ocr-entrypoint
COPY --from=docker docker/php/opcache.ini /usr/local/etc/php/conf.d/zz-opcache.ini
COPY --from=docker docker/php/uploads.ini /usr/local/etc/php/conf.d/zz-uploads.ini
RUN chmod +x /usr/local/bin/rt-ocr-entrypoint && mkdir -p storage/app/private storage/framework/cache storage/framework/sessions storage/framework/views bootstrap/cache && chown -R www-data:www-data storage bootstrap/cache
ENTRYPOINT ["rt-ocr-entrypoint"]
CMD ["php-fpm"]
