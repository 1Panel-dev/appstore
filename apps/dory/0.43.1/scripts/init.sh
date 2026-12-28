#!/bin/bash

# Generated from official installation evidence:
# - https://github.com/dorylab/dory/blob/v0.43.1/Dockerfile (node, UID/GID 1000:1000)
# - https://github.com/dorylab/dory/blob/v0.43.1/docker-compose.env.example

set -euo pipefail
umask 077

if [[ ! -f secrets.env ]]; then
    auth_secret=$(openssl rand -hex 32)
    ds_key=$(openssl rand -base64 32)
    printf 'BETTER_AUTH_SECRET=%s\nDS_SECRET_KEY=%s\n' "$auth_secret" "$ds_key" > secrets.env
fi

# Adjust host-mounted data directory permissions for the container runtime user.
if [ -d data ]; then
    chown -R 1000:1000 data
fi
