#!/bin/sh
set -e

# Default port (Cloud Run sets PORT, default to 8080 for local)
PORT=${PORT:-8080}

# Export variables for envsubst
export PORT

echo "Starting nginx with PORT=$PORT"

# Substitute PORT in nginx config template
envsubst '$PORT' < /etc/nginx/templates/default.conf.template > /etc/nginx/conf.d/default.conf

# Verify the config was created
if [ ! -f /etc/nginx/conf.d/default.conf ]; then
    echo "ERROR: Failed to create nginx config file"
    exit 1
fi

# Test nginx configuration
if ! nginx -t; then
    echo "ERROR: Nginx configuration test failed"
    cat /etc/nginx/conf.d/default.conf
    exit 1
fi

# Start nginx
echo "Starting nginx..."
exec nginx -g 'daemon off;'
