# DeepSeek V4 Flash 双机 GB10

在 1Panel 的 vLLM 部署页选择 `nvidia-0.25-optimized-for-2-gb10-ds-v4-flash`，按 rank 填写各节点的 RoCE IPv4。rank 0 是主节点，其余为 worker。

部署时根据权重选择 DeepSeek-V4-Flash-0731 或 DeepSeek-V4-Flash-Vision-Exp 的双机 GB10 Recipe。在主节点设置模型目录、端口、通信地址和网卡。集群脚本负责同步 worker、加载所需补丁以及为两个节点分配 rank。

停止后，主节点和工作节点都保留容器及其 Docker 日志。再次启动或重启时，Compose 会按需重建容器。重建或卸载会删除原容器及其日志。
