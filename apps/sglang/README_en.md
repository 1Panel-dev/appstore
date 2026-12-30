## Introduction

**SGLang** is an open-source inference framework for large language, vision-language, and diffusion models, optimized for agentic workloads, large-scale serving, and RL rollouts.

## Features

- **High-performance inference**: RadixAttention prefix cache reuse improves throughput for multi-turn and long-context workloads.
- **Structured output**: Supports JSON and other structured outputs for agents and tool calling.
- **Multimodal support**: Supports vision-language models (VLMs) and diffusion models.
- **OpenAI-compatible API**: Exposes /v1 compatible endpoints.
- **Tensor parallelism**: Use --tp to scale across multiple GPUs.

## Upgrading from 0.5.x to 1.0.1

You can keep the default model, inference API key and model directories. Check the following before upgrading.

- The new image uses CUDA 13.4. Verify that your host NVIDIA driver supports this image.
- If you set `CUSTOM_ARGS`, check the [upstream migration guide](https://github.com/sgl-project/sglang/releases/tag/v1.0.0) for removed flags that prevent startup. For example, replace `--disable-cuda-graph` with `--disable-decode-cuda-graph --disable-prefill-cuda-graph`.
- This package uses API key authentication, which is incompatible with `--grpc-port`. Admin operations such as loading LoRA adapters or updating weights require a separate admin key. You can set it through the container environment variable `SGLANG_ADMIN_API_KEY`.
- [Version 1.0.1](https://github.com/sgl-project/sglang/releases/tag/v1.0.1) returns HTTP 400 by default for image, audio and video URLs pointing to private network addresses.

## Usage

1. The host requires an NVIDIA GPU, a CUDA 13-compatible driver, and NVIDIA Container Toolkit; enable the "GPU" option during installation. If your driver only supports CUDA 12, use `lmsysorg/sglang:v0.5.19-cu129` (the last CUDA 12 image) as documented upstream.
2. After installation, call the OpenAI-compatible API at `http://<server-ip>:<api-port>/v1` with the API key from the app parameters.
3. Models are downloaded from Hugging Face; enable ModelScope in the parameters for networks in China, or place local models under `./data/models/` in the application installation directory (mounted as `/models` in the container).
4. The first start downloads and loads the model, so the health check may take a while.
5. This package is single-node and does not support RDMA/clustering; use container orchestration or Kubernetes for clusters.
6. `CUSTOM_ARGS` (Custom Arguments) is split on whitespace; quoted arguments are not preserved. For complex arguments, modify the compose file directly.

The default parameter `Qwen/Qwen3.5-4B` is a 4B model suitable for a single GPU; for larger models, adjust `TP_SIZE` to the available GPUs and replace the model.
