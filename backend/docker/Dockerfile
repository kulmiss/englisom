# PHP + Apache image for running EngliSom on your own PC.
FROM php:8.3-apache

# System libraries and PHP extensions that Laravel and Filament need.
RUN apt-get update && apt-get install -y --no-install-recommends \
        git unzip libzip-dev libicu-dev libpng-dev libjpeg-dev libwebp-dev libfreetype6-dev \
    && docker-php-ext-configure gd --with-jpeg --with-webp --with-freetype \
    && docker-php-ext-install pdo_mysql gd intl zip bcmath exif opcache \
    && a2enmod rewrite \
    && rm -rf /var/lib/apt/lists/*

# Composer (PHP package manager).
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Serve the Laravel "public" folder.
ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
RUN sed -ri 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf

# Bigger uploads (audio, images, CSV files).
RUN { echo 'upload_max_filesize=20M'; echo 'post_max_size=25M'; echo 'memory_limit=512M'; } > /usr/local/etc/php/conf.d/englisom.ini

COPY docker/entrypoint.sh /usr/local/bin/englisom-entrypoint
RUN chmod +x /usr/local/bin/englisom-entrypoint

WORKDIR /var/www/html
ENTRYPOINT ["englisom-entrypoint"]
CMD ["apache2-foreground"]
