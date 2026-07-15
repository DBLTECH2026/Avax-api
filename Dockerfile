FROM php:8.2-cli-alpine

WORKDIR /var/www

RUN apk add --no-cache \
    git \
    curl \
    zip \
    unzip \
    postgresql-dev \
    nodejs \
    npm \
    && docker-php-ext-install pdo pdo_pgsql

COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --optimize-autoloader

COPY . .

COPY package*.json ./
RUN npm install && npm run build

RUN cp .env.example .env \
    && php artisan key:generate

EXPOSE 8000

CMD ["sh", "-c", "php artisan migrate --force && php artisan config:cache && php artisan serve --host=0.0.0.0 --port=8000"]