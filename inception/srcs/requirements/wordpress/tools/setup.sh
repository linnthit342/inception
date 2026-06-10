#!/bin/bash

#set up the secretss keys and values for the wordpress
export WP_ADMIN_PW=$(cat /run/secrets/wp_admin_password)
export WP_USER_PW=$(cat /run/secrets/wp_user_password)
export WORDPRESS_DB_PASSWORD=$(cat /run/secrets/wp_db_password)

#if the wp-config file doesn't exist
if [ ! -f /var/www/html/wp-config.php ]; then

    #clean the existing files first
    echo "Removing existing files under /var/www/html..."
    rm -rf /var/www/html/*

    #download the wp-cli
    echo "Downloading wp-cli..."
    wp core download --allow-root

    #generate and create the wp-config.php file
    echo "Creating wp-config.php file..."
    wp config create \
    --dbname=$WORDPRESS_DB_NAME \
    --dbuser=$WORDPRESS_DB_USER \
    --dbpass=$WORDPRESS_DB_PASSWORD \
    --dbhost=${WORDPRESS_DB_HOST}:${MARIADB_PORT} \
    --allow-root
    
    # Wait for MariaDB to be ready
    echo "Waiting for database connection..."
    until wp db check --allow-root 2>/dev/null; do
        echo "Database not ready, waiting..."
        sleep 3
    done

    #core installation
    echo "Installing wp-core..."
    wp core install \
    --admin_user=$WP_ADMIN_NAME \
    --admin_password=$WP_ADMIN_PW \
    --url=$URL \
    --title=$TITLE \
    --admin_email=$ADMIN_EMAIL \
    --allow-root

    #additional(second) user creation
    wp user create $WP_USERNAME $WP_USER_EMAIL \
    --role=author \
    --user_pass=$WP_USER_PW \
    --allow-root

    #define siteurl
    sed -i "21adefine( 'WP_SITEURL', 'https://lwin.42.fr' );" /var/www/html/wp-config.php
    sed -i "21adefine( 'WP_HOME', 'https://lwin.42.fr' );" /var/www/html/wp-config.php
fi

#if the wp-config already exists, only execute the php-fpm directly

# start PHP-FPM in the foreground
echo "Starting PHP-FPM..."
exec /usr/sbin/php-fpm8.2 -F
