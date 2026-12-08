#!/bin/bash

dirs=(data conf logs)
owner="1001:1001"
mode="755"

mkdir -p data logs || exit $?
for dir in "${dirs[@]}"; do
    chown -R "$owner" "$dir"
    chmod -R "$mode" "$dir"
done
