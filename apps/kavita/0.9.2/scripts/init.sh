#!/bin/bash

set -e

tz=""
if command -v timedatectl >/dev/null 2>&1; then
    tz="$(timedatectl show -p Timezone --value 2>/dev/null || true)"
fi
if [ -z "$tz" ] && [ -r /etc/timezone ]; then
    tz="$(tr -d '[:space:]' < /etc/timezone)"
fi
if [ -z "$tz" ] && [ -L /etc/localtime ]; then
    tz="$(realpath --relative-to=/usr/share/zoneinfo /etc/localtime)"
fi
if [ -z "$tz" ] || [ ! -f "/usr/share/zoneinfo/$tz" ] || [ "$tz" = "/usr/share/zoneinfo" ]; then
    tz="UTC"
fi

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
