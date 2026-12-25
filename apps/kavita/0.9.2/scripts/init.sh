#!/bin/bash

set -e

tz=""
if command -v timedatectl >/dev/null 2>&1; then
    tz="$(timedatectl show -p Timezone --value 2>/dev/null || true)"
fi
if [ -z "$tz" ] && command -v uci >/dev/null 2>&1; then
    tz="$(uci get system.@system[0].zonename 2>/dev/null || true)"
fi
if [ -z "$tz" ] && [ -r /etc/config/system ]; then
    tz="$(sed -n "s/^[[:space:]]*option[[:space:]]*zonename[[:space:]]*['\"]\([^'\"]*\)['\"].*/\1/p" /etc/config/system | head -n 1)"
fi
if [ -z "$tz" ] && [ -r /etc/timezone ]; then
    tz="$(tr -d '[:space:]' < /etc/timezone)"
fi
if [ -z "$tz" ] && [ -L /etc/localtime ] && command -v readlink >/dev/null 2>&1; then
    tz="$(readlink /etc/localtime)"
    tz="${tz#/usr/share/zoneinfo/}"
fi
case "$tz" in
    ''|*..*|/*|*[!A-Za-z0-9_+/-]*|*/|*//*) tz="UTC" ;;
esac

if [ -s .env ]; then
    last="$(tail -c 1 .env; printf '.')"
    nl="$(printf '\n.')"
    if [ "${last%.}" != "${nl%.}" ]; then
        printf '\n' >> .env
    fi
fi

if [ -f .env ] && grep -q '^TZ=' .env; then
    sed -i "s|^TZ=.*|TZ=$tz|" .env
else
    printf 'TZ=%s\n' "$tz" >> .env
fi
