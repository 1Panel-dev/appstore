if [[ ! "${CONTAINER_NAME:-}" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]]; then
  echo "Invalid CONTAINER_NAME for instance cache" >&2
  exit 1
fi
INSTANCE_CACHE="/opt/1pds/instances/$CONTAINER_NAME/cache"
INSTANCE_DEPLOYMENT="/opt/1pds/instances/$CONTAINER_NAME/deployment"
WORKER_DIR="${WORKER_SCRIPT_DIR:-${WORKER_DIR:-$INSTANCE_DEPLOYMENT}}"
export HF_CACHE="${HF_CACHE:-$INSTANCE_CACHE}"
export WORKER_HF_CACHE="${WORKER_HF_CACHE:-$HF_CACHE}"
