#!/usr/bin/env bash
export PATH="/usr/local/cuda/bin:/usr/local/bin:${PATH:-}";
export CUDA_HOME="${CUDA_HOME:-/usr/local/cuda}";
export CUDA_PATH="${CUDA_PATH:-${CUDA_HOME}}";
export CUDAToolkit_ROOT="${CUDAToolkit_ROOT:-${CUDA_HOME}}";
export LD_LIBRARY_PATH="/usr/local/cuda/lib64:${LD_LIBRARY_PATH:-}";
API_KEY_ARGS=(); case "${DSPARK_API_KEYS:-}" in *[$'\r\n\v\f']*) echo "error: DSPARK_API_KEYS must be a single-line space-separated list" >&2; exit 2 ;; *\\*) echo "error: DSPARK_API_KEYS must not contain backslashes" >&2; exit 2 ;; esac; _dspark_keys_set=0; case "${DSPARK_API_KEYS:-}" in *[!$' \t']*) _dspark_keys_set=1 ;; esac; if [ -n "${VLLM_API_KEY:-}" ] && [ "${_dspark_keys_set}" = "1" ]; then echo "error: VLLM_API_KEY and DSPARK_API_KEYS are both set; set exactly one of them" >&2; exit 2; fi; if [ "${_dspark_keys_set}" = "1" ]; then read -r -a _dspark_keys <<< "${DSPARK_API_KEYS}"; for _dspark_key in "${_dspark_keys[@]}"; do case "${_dspark_key}" in -*) echo "error: DSPARK_API_KEYS contains a token beginning with '-'" >&2; exit 2 ;; esac; done; API_KEY_ARGS=(--api-key "${_dspark_keys[@]}"); fi;
if [ -z "${NCCL_IB_MERGE_NICS:-}" ]; then unset NCCL_IB_MERGE_NICS; fi;
if [ -z "${NCCL_NET_GDR_LEVEL:-}" ]; then unset NCCL_NET_GDR_LEVEL; fi;
if [ -z "${NCCL_NET_GDR_READ:-}" ]; then unset NCCL_NET_GDR_READ; fi;
if [ -z "${NCCL_DMABUF_ENABLE:-}" ]; then unset NCCL_DMABUF_ENABLE; fi;
ENCODING_SOURCE="${DSPARK_ENCODING_FILE:-}";
if [ -z "${ENCODING_SOURCE}" ]; then
  MODEL_HUB_DIR=$(printf '%s' "${DSPARK_MODEL:-deepseek-ai/DeepSeek-V4-Flash-0731}" | sed 's|/|--|g');
  if [ -n "${DSPARK_REVISION:-}" ] && [ -f "/cache/huggingface/hub/models--${MODEL_HUB_DIR}/snapshots/${DSPARK_REVISION}/encoding/encoding_dsv4.py" ]; then
    ENCODING_SOURCE="/cache/huggingface/hub/models--${MODEL_HUB_DIR}/snapshots/${DSPARK_REVISION}/encoding/encoding_dsv4.py";
  fi;
  if [ -z "${ENCODING_SOURCE}" ]; then
    for candidate in /cache/huggingface/hub/models--${MODEL_HUB_DIR}/snapshots/*/encoding/encoding_dsv4.py; do
      if [ -f "${candidate}" ]; then ENCODING_SOURCE="${candidate}"; break; fi;
    done;
  fi;
fi;
if [ -z "${ENCODING_SOURCE}" ]; then for candidate in /cache/huggingface/hub/models--deepseek-ai--DeepSeek-V4-Flash-0731/snapshots/*/encoding/encoding_dsv4.py; do if [ -f "${candidate}" ]; then ENCODING_SOURCE="${candidate}"; break; fi; done; fi;
if [ -z "${ENCODING_SOURCE}" ] && [ -f /models/encoding/encoding_dsv4.py ]; then ENCODING_SOURCE=/models/encoding/encoding_dsv4.py; fi;
if [ -n "${ENCODING_SOURCE}" ] && [ -f "${ENCODING_SOURCE}" ]; then cp "${ENCODING_SOURCE}" /usr/local/lib/python3.12/dist-packages/vllm/tokenizers/deepseek_v4_encoding.py || exit 1; python3 -c 'from pathlib import Path; p=Path("/usr/local/lib/python3.12/dist-packages/vllm/tokenizers/deepseek_v4.py"); s=p.read_text(); old="elif reasoning_effort in (\"max\", \"xhigh\"):\n                reasoning_effort = \"max\"\n            else:\n                reasoning_effort = \"high\""; new="elif reasoning_effort in (\"max\", \"xhigh\"):\n                reasoning_effort = \"max\"\n            elif reasoning_effort == \"high\":\n                reasoning_effort = \"high\"\n            else:\n                reasoning_effort = \"low\""; updated=s.replace(old,new); assert new in updated; p.write_text(updated)' || exit 1; python3 /opt/dspark-patches/hotfix-encoding-dsv4-issue21.py || exit 1; else echo "WARN: encoding_dsv4.py not found (set DSPARK_ENCODING_FILE or check the model snapshot) - encoder copy, reasoning-effort mapping and issue21 skipped" >&2; fi; if [ "${DSPARK_ENABLE_ISSUE31_GPU_HOTFIX:-0}" = "1" ]; then python3 /opt/dspark-patches/hotfix-dsv4-issue31-v2-thinking-budget-gpu.py || exit 1; fi; python3 /opt/dspark-patches/hotfix-dsv4-issue55-tool-truncation.py || exit 1;
if [ "${DSPARK_SKIP_ISSUE22_HOTFIX:-0}" != "1" ]; then if [ ! -f /opt/dspark-patches/hotfix-nvfp4-ds-mla-issue22.sh ]; then echo "FATAL: /opt/dspark-patches/hotfix-nvfp4-ds-mla-issue22.sh missing" >&2; exit 1; fi; bash /opt/dspark-patches/hotfix-nvfp4-ds-mla-issue22.sh || exit 1; fi;
if [ "${DSPARK_SKIP_SPIN_WAIT_HOTFIX:-0}" != "1" ]; then if [ ! -f /opt/dspark-patches/hotfix-gb10-spin-wait.sh ]; then echo "FATAL: /opt/dspark-patches/hotfix-gb10-spin-wait.sh missing" >&2; exit 1; fi; bash /opt/dspark-patches/hotfix-gb10-spin-wait.sh || exit 1; fi;
if [ "${DSPARK_SKIP_HOTFIX:-0}" != "1" ]; then for _hf in hotfix-dsv4-mtp-buffer-50312.sh hotfix-dsv4-skip-topk-49486.sh hotfix-dsv4-dense-prefill-indexer-48407.sh hotfix-dsv4-skip-empty-c128-48957.sh hotfix-dsv4-flashmla-workspace-50298.sh hotfix-dsv4-grammar-advance.sh; do if [ ! -f /opt/dspark-patches/${_hf} ]; then echo "FATAL: /opt/dspark-patches/${_hf} missing" >&2; exit 1; fi; bash /opt/dspark-patches/${_hf} || exit 1; done; fi;
if [ "${_dspark_keys_set}" = "1" ] || [ -n "${VLLM_API_KEY:-}" ]; then bash /opt/dspark-patches/hotfix-vllm-redact-api-key-log.sh || exit 1; bash /opt/dspark-patches/hotfix-vllm-redact-api-key-log.sh --status || exit 1; fi;
python3 /opt/dspark-patches/hotfix-vllm-empty-encoder-output.py || exit 1; python3 /opt/dspark-patches/hotfix-dsv4-issue27-partial-prefill-concurrency.py || exit 1; python3 /opt/dspark-patches/hotfix-dsv4-issue43-decode-fairness-and-diag.py || exit 1; python3 /opt/dspark-patches/hotfix-dsv4-issue26-hybrid-swa-min.py || exit 1; python3 /opt/dspark-patches/hotfix-dsv4-issue133-triton-specialization.py || exit 1; if [ "${DSPARK_SKIP_SUPPRESS_STOPS_HOTFIX:-0}" != "1" ]; then python3 /opt/dspark-patches/hotfix-dsv4-suppress-stops-in-reasoning.py || exit 1; fi;
if [ "${DSPARK_ENABLE_ASSISTANT_FINAL_HOTFIX:-0}" = "1" ]; then python3 /opt/dspark-patches/hotfix-dsv4-assistant-final-continuation.py || exit 1; fi;
if [[ ${DSPARK_DEPLOY_PROFILE:-flash-0731} == vision-exp ]]; then
  python3 /opt/dspark-patches/hotfix-dsv4-vision-exp.py || exit 1
fi
model=$1
shift
if [[ ${ABLITERATED:-0} == 1 ]]; then model=$DSPARK_MODEL; fi
if [[ -n ${DSPARK_REVISION:-} ]]; then set -- "$@" --revision "$DSPARK_REVISION"; fi
if [[ ${ENABLE_VLLM_GB10_PATCH:-0} == 1 ]]; then
  python3 -m pip install -e /opt/vllm-gb10-hybrid-nvfp4 --no-deps || exit 1
  export VLLM_PLUGINS="${VLLM_PLUGINS:-gb10_hybrid_nvfp4}"
  set -- "$@" --quantization modelopt_gb10_hybrid
fi
# Replace the panel-generated listener with the address used by the launcher and its health checks.
if [[ ${1:-} == --host && ${3:-} == --port ]]; then shift 4; fi
exec /usr/local/bin/vllm serve "$model" --host "$VLLM_HOST" --port "$VLLM_PORT" "$@" "${API_KEY_ARGS[@]}"
