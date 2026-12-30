#!/bin/bash
set -euo pipefail

env_tmp=$(mktemp .env.XXXXXX)
trap 'rm -f "$env_tmp"' EXIT
cat .env > "$env_tmp"

ensure_secret() {
  local key=$1 value
  if grep -q "^${key}=" .env; then
    return
  fi
  if [[ "$key" == NACOS_GENERATED_AUTH_TOKEN ]]; then
    value=$(head -c 32 /dev/urandom | base64)
  else
    value=$(od -An -v -N32 -tx1 /dev/urandom | tr -d '[:space:]')
  fi
  printf '\n%s=%s\n' "$key" "$value" >> "$env_tmp"
}

ensure_secret NACOS_GENERATED_AUTH_IDENTITY_KEY
ensure_secret NACOS_GENERATED_AUTH_IDENTITY_VALUE
ensure_secret NACOS_GENERATED_AUTH_TOKEN
mv "$env_tmp" .env
