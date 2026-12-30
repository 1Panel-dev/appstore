#!/bin/bash

# Generated from official installation evidence:
#   https://evershop.io/docs/development/knowledge-base/translation
#   https://github.com/evershopcommerce/evershop/tree/dev/translations
# Replaces the bundled translations with the latest upstream ones when download
# succeeds; otherwise keeps the bundled translations.

set -euo pipefail

TARGET="./app/translations"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

URLS=(
  "https://codeload.github.com/evershopcommerce/evershop/tar.gz/refs/heads/dev"
  "https://gh-proxy.org/https://github.com/evershopcommerce/evershop/archive/refs/heads/dev.tar.gz"
  "https://gitee.com/mirrors/evershop/repository/archive/dev.tar.gz"
)

SRC=""
for url in "${URLS[@]}"; do
  echo "[upgrade] Downloading EverShop translations from $url"
  rm -rf "$TMP_DIR/source.tar.gz" "$TMP_DIR/evershop-dev"
  if curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 600 \
       "$url" -o "$TMP_DIR/source.tar.gz" \
     && tar -xzf "$TMP_DIR/source.tar.gz" -C "$TMP_DIR" --wildcards "evershop-dev/translations/*" \
     && [ -d "$TMP_DIR/evershop-dev/translations" ]; then
    SRC="$TMP_DIR/evershop-dev/translations"
    break
  fi
  echo "[upgrade] Failed to obtain translations from $url, trying next source..." >&2
done

if [ -z "$SRC" ]; then
  echo "[upgrade] Failed to download translation files"
  exit 0
fi

rm -rf "$TARGET"
mkdir -p "$(dirname "$TARGET")"
mv "$SRC" "$TARGET"
echo "[upgrade] Replaced bundled translations with latest upstream catalog in $TARGET"
