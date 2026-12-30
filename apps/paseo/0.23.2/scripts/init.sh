#!/bin/bash

set -e

mkdir -p data/paseo-home data/workspace
if [ ! -f data/paseo-home/.npmrc ]; then
  echo "prefix=/home/paseo/.npm" > data/paseo-home/.npmrc
fi
if [ ! -f data/paseo-home/.profile ]; then
  echo 'export PATH="/home/paseo/.npm/bin:$PATH"' > data/paseo-home/.profile
fi
chown -R 1000:1000 data
