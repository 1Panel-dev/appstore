## 产品介绍

**Strata** 是一款本地大语言模型推理引擎，可以结合系统内存与 GPU 显存运行受支持的模型，并提供 OpenAI 兼容 API。

## 使用说明

- 此版本使用 CUDA 13，需要 Linux x86_64、兼容的 NVIDIA RTX 显卡、580 或更高版本的 NVIDIA 驱动及 NVIDIA Container Toolkit。安装时请在「高级设置」中勾选「开启 GPU 支持」。
- 首次启动时，模型系列和模型均留空可让 Strata 根据显卡选择并下载模型。也可以指定上游支持的组合，例如模型系列 `qwen`、模型 `IQ3_XXS`。模型和配置保存在应用目录的 `data/` 下。
- OpenAI 兼容接口的基础地址为 `http://<服务地址>:<端口>/v1`。API 密钥留空时由 Strata 自动生成，服务就绪后在容器终端运行 `strata launch --show-key --preset docker` 即可查看。
