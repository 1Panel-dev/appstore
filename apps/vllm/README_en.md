## Setup Notes

### NVIDIA versions

1. Register an account at `https://huggingface.co/` and get model access to create a token.
2. Ensure the machine has an NVIDIA GPU.
3. Modify the `/etc/docker/daemon.json` file and add:

```json
   "runtimes": {
      "nvidia": {
      "path": "nvidia-container-runtime",
      "runtimeArgs": []
      }
   }
```

4. Install the nvidia-container-runtime and nvidia-docker2 components.

### NVIDIA GB10 Dual Node Version

Uses the custom image `1panel/vllm:0.25-optimized-for-2-gb10-ds-v4-flash` maintained by 1Panel.

1. Enter the RoCE IPv4 addresses of both NVIDIA GB10 servers in rank order on the deployment page. Rank 0 is the head and rank 1 is the worker.
2. The head must have passwordless SSH access to the worker. Both hosts require Docker, NVIDIA Container Toolkit, and a working RoCE/InfiniBand device.
3. The model must already exist at `/opt/1panel/ai/DeepSeek-V4-Flash-0731` on both hosts.
4. Runtime parameters, interfaces, and node addresses are stored in the version `.env`; use `scripts/start.sh` and `scripts/stop.sh` for the two-node lifecycle.
5. Qwen and DS scripts prepare images on both nodes in parallel, with a 50-minute pull timeout per node. The worker requires GNU coreutils (`timeout`); the DS head also requires Python 3. When VL sidecar is enabled and its configuration is present, DS also prepares its images; the main and sidecar images share the same 50-minute budget per node. Container startup then disables further image pulls. A local DS supervisor cleans up the entire command process group when its deadline expires or the parent script exits. Remote pulls retain their 50-minute limit, with 10 additional seconds on the head for remote termination and SSH cleanup. Readiness uses elapsed time, including checks and log reads, with a budget of `WAIT_ATTEMPTS × WAIT_SECONDS`: 200 × 15 seconds (50 minutes) by default. Health is checked before reading logs; each node’s log read is capped at 5 seconds and the remaining readiness budget. 1Panel limits each start/restart script to 2 hours, covering stop (for restart), pulls, deployment, readiness, and subsequent warmup.
6. GB10 upgrades retain the existing flow: before stopping the old service, 1Panel pulls or checks local images according to the upgrade form, with a 24-hour timeout per image pull. After cutover, the startup script still prepares images on each node using the saved `IMAGE_PULL_POLICY`, with a 50-minute script pull timeout. Remote images are not prepared before shutdown. Install and upgrade tasks have no fixed outer timeout; the 2-hour limit applies to each start/restart script. Update the backend alongside the app package.

### NVIDIA GB10 Dual Node Qwen3.8 Version

For vLLM 0.34.0, select the dual-GB10 0.34.0 app and matching recipe. The defaults use native MTP3, 12 GiB of KV cache per GPU and versioned caches on each node. See the [deployment and migration guide](nvidia-0.34.0-optimized-for-2-gb10-qwen3.8-flash-next-nvfp4/README.md).

### Ascend 310P version

1. The host must have the Ascend driver/CANN installed, and `npu-smi info` must list the NPU correctly.
2. Verify that `/dev/davinci*`, `/dev/davinci_manager`, `/dev/devmm_svm`, and `/dev/hisi_hdc` exist on the host.
3. The Ascend Compose file mounts NPU devices and driver directories explicitly, so do not enable the generic GPU configuration.
4. Atlas 300I DUO / Ascend 310P should not depend on `triton` or `triton-ascend`. If `module 'triton' has no attribute 'language'` appears, check and uninstall residual packages in the container.
5. Prefer Qwen3 W8A8SC-310 adapted models for stable use. Qwen3.5/Qwen3.6 support is preview-level and may need model-specific launch arguments.

## Introduction

**vLLM** is a fast and easy-to-use library for LLM inference and serving.

vLLM is fast with:

- State-of-the-art serving throughput
- Efficient management of attention key and value memory with **PagedAttention**
- Continuous batching of incoming requests
- Fast model execution with CUDA/HIP graph
- Quantizations: [GPTQ](https://arxiv.org/abs/2210.17323), [AWQ](https://arxiv.org/abs/2306.00978), INT4, INT8, and FP8.
- Optimized CUDA kernels, including integration with FlashAttention and FlashInfer.
- Speculative decoding
- Chunked prefill

**Performance benchmark**: We include a [performance benchmark](https://buildkite.com/vllm/performance-benchmark/builds/4068) that compares the performance of vLLM against other LLM serving engines ([TensorRT-LLM](https://github.com/NVIDIA/TensorRT-LLM), [text-generation-inference](https://github.com/huggingface/text-generation-inference) and [lmdeploy](https://github.com/InternLM/lmdeploy)).

vLLM is flexible and easy to use with:

- Seamless integration with popular Hugging Face models
- High-throughput serving with various decoding algorithms, including *parallel sampling*, *beam search*, and more
- Tensor parallelism and pipeline parallelism support for distributed inference
- Streaming outputs
- OpenAI-compatible API server
- Support NVIDIA GPUs, AMD CPUs and GPUs, Intel CPUs and GPUs, PowerPC CPUs, TPU, and AWS Neuron.
- Prefix caching support
- Multi-lora support

vLLM seamlessly supports most popular open-source models on HuggingFace, including:

- Transformer-like LLMs (e.g., Llama)
- Mixture-of-Expert LLMs (e.g., Mixtral)
- Embedding Models (e.g. E5-Mistral)
- Multi-modal LLMs (e.g., LLaVA)

Find the full list of supported models [here](https://docs.vllm.ai/en/latest/models/supported_models.html).
