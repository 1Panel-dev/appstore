#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

bash "$SCRIPT_DIR/stop.sh"

set -a
# shellcheck disable=SC1091
source "$APP_DIR/.env"
set +a

head_cache_override=${HF_CACHE:-}
worker_cache_override=${WORKER_HF_CACHE:-$head_cache_override}
source "$SCRIPT_DIR/instance-paths.sh"

if [[ -z "$head_cache_override" ]]; then
  python3 "$SCRIPT_DIR/cleanup-cache.py" "$INSTANCE_CACHE" "$DSPARK_MODEL_HOST" ||
    echo "Warning: Instance cache cleanup incomplete on head: $INSTANCE_CACHE" >&2
fi
if [[ -z "$worker_cache_override" ]]; then
  ssh -o BatchMode=yes -o ConnectTimeout=10 "$WORKER_HOST" \
    "$(printf 'python3 - %q %q' "$INSTANCE_CACHE" "$DSPARK_MODEL_HOST")" < "$SCRIPT_DIR/cleanup-cache.py" ||
    echo "Warning: Instance cache cleanup incomplete on $WORKER_HOST: $INSTANCE_CACHE" >&2
fi

env_digest=$(sed $'1s/^\xEF\xBB\xBF//; s/\r$//' "$APP_DIR/.env" | sha256sum)
ssh -o BatchMode=yes -o ConnectTimeout=10 "$WORKER_HOST" \
  "$(printf 'python3 - %q %q %q' "$WORKER_DIR" "$INSTANCE_DEPLOYMENT" "${env_digest%% *}")" < "$SCRIPT_DIR/cleanup-worker.py" ||
  echo "Warning: Deployment cleanup incomplete on $WORKER_HOST: $WORKER_DIR" >&2
