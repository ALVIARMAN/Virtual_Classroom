#!/bin/sh

# Exit immediately if a command exits with a non-zero status
set -e

echo "Waiting for Database..."
while ! nc -z $DB_HOST $DB_PORT; do
  sleep 0.1
done
echo "Database started"

echo "Waiting for Redis..."
while ! nc -z $REDIS_HOST $REDIS_PORT; do
  sleep 0.1
done
echo "Redis started"

# Run migrations
echo "Ensuring migrations are detected..."
python manage.py makemigrations --noinput

echo "Running migrations..."
python manage.py migrate --noinput

# Execute the passed command
exec "$@"
