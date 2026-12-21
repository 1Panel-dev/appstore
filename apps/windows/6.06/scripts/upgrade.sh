#!/bin/bash

if [[ -f ./.env ]]; then
  if grep -q '^PANEL_APP_PORT_RDP=' ./.env; then
    echo "PANEL_APP_PORT_RDP 已存在"
  else
    echo 'PANEL_APP_PORT_RDP=3389' >> ./.env
  fi
else
  echo ".env 文件不存在"
fi
