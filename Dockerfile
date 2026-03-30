FROM php:8.3-fpm-alpine

RUN apk add --no-cache \
    bash git curl libpng-dev libjpeg-turbo-dev freetype-dev \
    oniguruma-dev libxml2-dev zip unzip postgresql-dev \
    nodejs yarn

# Install PHP extensions: redis, pdo_pgsql, and gd
RUN apk add --no-cache --virtual .build-deps $PHPIZE_DEPS \
    && pecl install redis \
    && docker-php-ext-enable redis \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install pdo pdo_pgsql mbstring exif pcntl bcmath gd \
    && apk del .build-deps

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www

COPY . .

# 1. Install PHP dependencies
RUN composer install --no-dev --optimize-autoloader

# 2. Install Node dependencies and build frontend assets
RUN yarn install && yarn build

# 3. Set directory permissions
RUN chmod -R 777 storage bootstrap/cache

# 4. Create storage symbolic link
RUN php artisan storage:link

# Expose the port
EXPOSE 10000

# Start command: run migrations and seeds, then start Horizon and the server
CMD php artisan migrate --force && \
    php artisan db:seed --force && \
    php artisan horizon & \
    php artisan serve --host=0.0.0.0 --port=10000
