#!/bin/sh
# Replace __BACKEND_HOST__ placeholder with actual backend hostname
sed -i "s|__BACKEND_HOST__|${BACKEND_HOST}|g" /etc/nginx/conf.d/default.conf
exec nginx -g 'daemon off;'
