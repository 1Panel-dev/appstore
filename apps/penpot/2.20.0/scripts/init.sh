#!/bin/bash

# Generated from official installation evidence:
# - https://help.penpot.app/technical-guide/configuration/#secret-key
# - https://github.com/penpot/penpot/blob/2.20.0/docker/images/docker-compose.yaml
# - https://help.penpot.app/technical-guide/getting-started/docker/#upgrade-to-220

if [ ! -f .env ]; then
    touch .env
fi

get_env() {
    sed -n "s/^$1=//p" .env | tail -n 1 | sed -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'$/\1/"
}

gen_secret() {
    LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom | head -c "$1"
}

ensure_newline() {
    if [ -s .env ] && [ -n "$(tail -c 1 .env)" ]; then
        printf '\n' >> .env
    fi
}

if [ -z "$(get_env POSTGRES_PASSWORD)" ]; then
    sed -i '/^POSTGRES_PASSWORD=/d' .env
    ensure_newline
    printf 'POSTGRES_PASSWORD="%s"\n' "$(gen_secret 32)" >> .env
fi

if [ -z "$(get_env PENPOT_SECRET_KEY)" ]; then
    sed -i '/^PENPOT_SECRET_KEY=/d' .env
    ensure_newline
    printf 'PENPOT_SECRET_KEY="%s"\n' "$(gen_secret 86)" >> .env
fi
