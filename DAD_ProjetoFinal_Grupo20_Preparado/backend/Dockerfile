# Laravel API — imagem Linux para o Kubernetes da ESTG
FROM php:8.4-cli-alpine
RUN apk add --no-cache sqlite-dev oniguruma-dev ca-certificates \
    && docker-php-ext-install pdo_sqlite mbstring
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader --no-scripts
COPY . .
RUN mkdir -p bootstrap/cache storage/framework/cache/data storage/framework/sessions \
     storage/framework/testing storage/framework/views storage/logs /data \
  && php artisan package:discover --ansi \
  && chown -R www-data:www-data /app /data
USER www-data
EXPOSE 8000
CMD ["php", "artisan", "serve", "--host=0.0.0.0", "--port=8000"]
