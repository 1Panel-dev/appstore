#!/bin/bash

set -euo pipefail

ENV_FILE="./.env"

if [[ -f "$ENV_FILE" ]]; then
  if grep -q '^ENCRYPTION_KEY=' "$ENV_FILE"; then
    echo "ENCRYPTION_KEY 已存在"
  else
    if [[ -s "$ENV_FILE" ]] && [[ -n "$(tail -c 1 "$ENV_FILE")" ]]; then
      echo "" >> "$ENV_FILE"
    fi
    echo "ENCRYPTION_KEY=$(od -An -tx1 -N32 /dev/urandom | tr -d ' \n')" >> "$ENV_FILE"
    echo "已添加 ENCRYPTION_KEY"
  fi
else
  echo ".env 文件不存在"
fi
