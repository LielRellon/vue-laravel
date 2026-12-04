# ---------- STAGE 1: Build assets ----------
FROM node:20 AS node_builder

WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build


# ---------- STAGE 2: PHP dependencies ----------
FROM composer:2 AS composer_builder

WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --optimize-autoloader


# ---------- STAGE 3: Production runtime ----------
FROM php:8.4-fpm

WORKDIR /var/www

# Install only runtime dependencies
RUN apt-get update && apt-get install -y \
    libpng-dev libzip-dev libonig-dev \
    && docker-php-ext-install pdo_mysql mbstring zip \
    && rm -rf /var/lib/apt/lists/*

# Copy built dependencies
COPY --from=composer_builder /app/vendor ./vendor
COPY --from=node_builder /app/public ./public

# Copy application code (without node_modules / vendor)
COPY . .

# Security: non-root user
RUN chown -R www-data:www-data /var/www
USER www-data

EXPOSE 9000
CMD ["php-fpm"]