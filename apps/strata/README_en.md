## Introduction

**Strata** is a local inference engine that uses system RAM alongside GPU memory to run supported language models. It exposes an OpenAI-compatible API.

## Usage

- This CUDA 13 package requires x86_64 Linux, a compatible NVIDIA RTX GPU, NVIDIA driver 580 or newer, and the NVIDIA Container Toolkit. Select **Enable GPU Support** under **Advanced settings** during installation.
- On first start, leave both model fields empty to let Strata select and download a model for your GPU. To choose a supported model explicitly, enter its family and model name, for example `qwen` and `IQ3_XXS`. Models and settings are stored in the app's `data/` directory.
- The OpenAI-compatible API is available at `http://<host>:<port>/v1`. Leave the API key empty to let Strata generate one. Once the service is ready, run `strata launch --show-key --preset docker` in the container terminal to view it.
