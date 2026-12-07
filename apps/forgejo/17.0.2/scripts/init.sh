#!/bin/bash

set -e

# renovate: datasource=docker depName=codeberg.org/forgejo/forgejo
IMAGE=codeberg.org/forgejo/forgejo:17.0.2
ssh_listen_port=22

# https://forgejo.org/docs/v17.0/admin/installation/docker/#using-rootless-image
if grep -Eq "^ROOTLESS=['\"]?true['\"]?$" .env; then
    IMAGE="${IMAGE}-rootless"
    ssh_listen_port=2222
    mkdir -p ./data-rootless/forgejo ./data-rootless/conf
    chown -R 1000:1000 ./data-rootless/forgejo ./data-rootless/conf
fi

tmp_env=$(mktemp .env.XXXXXX)
trap 'rm -f "$tmp_env"' EXIT
{
    printf 'IMAGE=%s\nFORGEJO_SSH_LISTEN_PORT=%s\n' "$IMAGE" "$ssh_listen_port"
    sed -E -e '/^(IMAGE|FORGEJO_SSH_LISTEN_PORT)=/d' \
        -e "s/^PANEL_DB_TYPE=['\"]?mariadb['\"]?$/PANEL_DB_TYPE='mysql'/" .env
} > "$tmp_env"
mv "$tmp_env" .env
