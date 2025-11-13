FROM php:8.2-fpm-alpine

WORKDIR /var/www/html

COPY src/ /var/www/html/

RUN chown -R www-data:www-data /var/www/html

EXPOSE 9000
CMD ["php-fpm"]