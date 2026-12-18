## 四台 GB10 部署 GLM-5.3-Flash-NVFP4

在 1Panel 的 vLLM 部署页选择 NVIDIA 自定义版本 `nvidia-0.35.0-optimized-for-4-gb10-glm-5.3-flash-nvfp4`。同步 Recipes 后选择 **GLM-5.3-Flash-NVFP4 (4×GB10, 1M MTP)**。

### 部署准备

- 四台 Linux ARM64 GB10 安装 Docker、Compose v2、NVIDIA 容器运行时、Python 3.10+ 和 iproute2。主节点需要 `flock`，运行面板的用户需能通过 RoCE IP 免密 SSH 到其余三台节点，且已信任主机密钥。
- 四台节点在相同路径放置完整的 `nv-community/GLM-5.3-Flash-NVFP4`，默认路径为 `/opt/1panel/ai/models/nv-community/GLM-5.3-Flash-NVFP4`。启动前会核对配置、分词器、权重索引及其引用的全部分片。模型只读挂载到 `/models`。
- 四台机器使用相同的 RoCEv2 接口名称和 GID 索引。按 rank 0 到 3 填写四个不同的高速 IPv4，首项为主节点。默认 `ETH_IF=enp1s0f0np0`、`IB_IF=rocep1s0f0`、`GID_INDEX=3`，如有不同请在应用的 `.env` 中调整。
- 每台机器需能获取同一个含 MTP 补丁的 ARM64 镜像。默认缺失时自动拉取，勾选拉取镜像会在集群启动时重新拉取。也可提前在每台节点执行以下命令。

```bash
docker pull swr.cn-south-1.myhuaweicloud.com/vllm/vllm/vllm-openai:glm53-aarch
```

如需使用 Docker Hub，维护者可在 containers 仓库手动运行 GLM 四节点 ARM64 镜像同步工作流。同步完成后，可将面板镜像改为 `1panel/vllm:0.35.0-optimized-for-4-gb10-glm-5.3-flash-nvfp4`。

### 启动与检查

面板将配方参数写入 `START_COMMAND`，并把配方环境变量写入 Compose。应用脚本校验四节点镜像一致性、模型文件、网络和 GPU 占用，将随包的 `chat_template.jinja` 分发至各节点并只读挂载到 `/run/glm-chat-template.jinja`。三个 worker 使用 `--headless`，随后启动主节点。请通过面板操作整个集群。

默认使用 TP4、1,048,576 token 上下文、最多 16 条序列、每节点 12 GiB FP8 E4M3 KV 缓存和 3 个 MTP 草稿 token。仅支持文本，默认关闭思考。API 模型名为 `GLM-5.3-Flash`。实际可用上下文及并发取决于集群运行情况。

默认 API 端口为 `8093`，分布式端口为 `29735`。使用 host 网络，按需配置 API Key 并限制端口访问。主节点可用以下命令检查服务，启用鉴权后请为模型查询添加 Bearer 令牌。

```bash
curl -fsS http://127.0.0.1:8093/health
curl -fsS http://127.0.0.1:8093/v1/models
```

启动失败会保留已创建的容器，可查看对应节点的容器日志。修复后通过面板重启。卸载会移除集群容器、工作节点配置和各节点分发的模板，保留模型及缓存。
