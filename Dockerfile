FROM php:8.3-apache-bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates libonig-dev libcurl4-openssl-dev \
    && docker-php-ext-install -j2 pdo_mysql mbstring curl opcache \
    && a2enmod rewrite \
    && rm -rf /var/lib/apt/lists/*

COPY api/ /var/www/html/api/
COPY deploy/apache.conf /etc/apache2/sites-available/000-default.conf
COPY deploy/php.ini /usr/local/etc/php/conf.d/errandly.ini
COPY deploy/start.sh /usr/local/bin/errandly-start
RUN sed -i 's/\r$//' /usr/local/bin/errandly-start \
    && chmod 755 /usr/local/bin/errandly-start

ENV PORT=10000 \
    ERRANDLY_DEMO=0 \
    ERRANDLY_DB_TLS_REQUIRED=1 \
    ERRANDLY_DB_SSL_CA=/etc/ssl/certs/ca-certificates.crt

EXPOSE 10000
CMD ["/usr/local/bin/errandly-start"]
