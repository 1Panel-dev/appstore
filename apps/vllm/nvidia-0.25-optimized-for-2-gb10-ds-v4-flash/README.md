# DeepSeek V4 Flash 双机 GB10

在 1Panel 的 vLLM 部署页选择 `nvidia-0.25-optimized-for-2-gb10-ds-v4-flash`，按 rank 填写各节点的 RoCE IPv4。rank 0 是主节点，其余为 worker。

部署时根据权重选择 DeepSeek-V4-Flash-0731 或 DeepSeek-V4-Flash-Vision-Exp 的双机 GB10 Recipe。在主节点设置模型目录、端口、通信地址和网卡。集群脚本负责同步 worker、加载所需补丁以及为两个节点分配 rank。

新实例默认在主、从节点各自使用 `/opt/1pds/instances/<容器名>/cache`。首次启动会重新预热，停止和重启会复用缓存。卸载时清理两端自动分配的实例缓存，清理失败会记录节点和路径。

已有实例继续使用已保存的 `HF_CACHE` 和 `WORKER_HF_CACHE`。显式配置的缓存路径（包括旧版的 `/opt/1pds/cache`）在卸载时保留。从节点未单独配置时沿用主节点的缓存路径。

新实例的从节点部署文件位于 `/opt/1pds/instances/<容器名>/deployment`。已有实例继续使用原来的部署目录。卸载会先确认主、从节点都已移除本项目的容器；确认失败时中止。之后的缓存和部署文件清理失败会记录警告。对于旧版共享部署目录，仅在从节点保存的环境文件与本实例同步的内容一致时清理对应文件。
