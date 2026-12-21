#!/bin/bash

ENV_FILE="./.env"

if [[ -f "$ENV_FILE" ]]; then
  if grep -q '^PANEL_APP_PORT_RDP=' "$ENV_FILE"; then
    echo "PANEL_APP_PORT_RDP 已存在"
  else
    if [[ -s "$ENV_FILE" ]] && [[ -n "$(tail -c 1 "$ENV_FILE")" ]]; then
      echo "" >> "$ENV_FILE"
    fi
    echo 'PANEL_APP_PORT_RDP=3389' >> "$ENV_FILE"
    echo "已添加 PANEL_APP_PORT_RDP=3389"
  fi
else
  echo ".env 文件不存在"
fi
