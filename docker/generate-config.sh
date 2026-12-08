#!/bin/sh
# Renders /usr/share/nginx/html/config.json at container start.
# POSIX-shell port of client/scripts/generate-config.mjs, so the runtime
# image does not need Node.js. Same variables, rules and output.
set -eu

OUT="${CONFIG_OUT:-/usr/share/nginx/html/config.json}"
errors=""

trim() { printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

API_BASE_URL="$(trim "${API_BASE_URL:-}")"
APP_ENVIRONMENT="$(trim "${APP_ENVIRONMENT:-}")"

if [ -z "$API_BASE_URL" ]; then
    errors="${errors}  - API_BASE_URL is missing or empty\n"
else
    case "$API_BASE_URL" in
        http://?*|https://?*|HTTP://?*|HTTPS://?*) ;;
        *) errors="${errors}  - API_BASE_URL must start with http:// or https:// followed by a host\n" ;;
    esac
    case "$API_BASE_URL" in
        *[[:space:]]*) errors="${errors}  - API_BASE_URL must not contain spaces\n" ;;
    esac
    host="${API_BASE_URL#*://}"
    host="${host%%/*}"
    case "$host" in
        "" | /*) errors="${errors}  - API_BASE_URL has no host name\n" ;;
        *@*) errors="${errors}  - API_BASE_URL must not contain credentials\n" ;;
    esac
    case "$API_BASE_URL" in
        *\?* | *\#*) errors="${errors}  - API_BASE_URL must not contain a query string or fragment\n" ;;
    esac
    # Keep the JSON output safe.
    case "$API_BASE_URL" in
        *\"* | *\\*) errors="${errors}  - API_BASE_URL must not contain quotes or backslashes\n" ;;
    esac
fi

if [ -z "$APP_ENVIRONMENT" ]; then
    errors="${errors}  - APP_ENVIRONMENT is missing or empty\n"
else
    case "$APP_ENVIRONMENT" in
        development | staging | production) ;;
        *) errors="${errors}  - APP_ENVIRONMENT=\"$APP_ENVIRONMENT\" must be one of development, staging, production\n" ;;
    esac
fi

if [ -n "$errors" ]; then
    printf 'ERROR: cannot render config.json.\n%bRequired: API_BASE_URL, APP_ENVIRONMENT\n' "$errors" >&2
    exit 1
fi

# Remove trailing slashes.
API_BASE_URL="$(printf '%s' "$API_BASE_URL" | sed 's:/*$::')"

if [ "$APP_ENVIRONMENT" = "production" ]; then
    case "$API_BASE_URL" in
        http://* | HTTP://*) echo "WARNING: API_BASE_URL uses plain http:// in production; the access token would travel unencrypted." >&2 ;;
    esac
fi

printf '{\n  "apiBaseUrl": "%s",\n  "environment": "%s"\n}\n' "$API_BASE_URL" "$APP_ENVIRONMENT" > "$OUT"
echo "Rendered $OUT (environment: $APP_ENVIRONMENT)"
