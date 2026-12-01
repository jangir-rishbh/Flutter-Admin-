#!/usr/bin/env bash
set -e

# Ensure .env.local exists for Flutter asset bundling during Vercel CI builds
if [ ! -f .env.local ]; then
  touch .env.local
fi

# Strictly read production backend URL from Vercel Environment Variables (API_URL or NEXT_PUBLIC_API_URL)
PROD_URL="${API_URL:-${NEXT_PUBLIC_API_URL:-}}"
if [ -n "$PROD_URL" ]; then
  flutter build web --release --dart-define="API_URL=${PROD_URL}"
else
  flutter build web --release
fi
