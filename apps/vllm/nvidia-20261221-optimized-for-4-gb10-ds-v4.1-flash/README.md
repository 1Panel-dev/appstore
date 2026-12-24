## 四台 GB10 部署 DeepSeek-V4.1-Flash-1017

在 1Panel 的 vLLM 部署页选择 `nvidia-20261221-optimized-for-4-gb10-ds-v4.1-flash`，按 rank 填写各节点的 RoCE IPv4。rank 0 是主节点，其余为 worker。

应用版本 `20261221` 对应上游镜像 `juilpark/spark-ds41f:1221-homelab-4167330a`。版本号采用 `YYYYMMDD` 日期格式，与 vLLM 官方版本号无关。同一日期版本的打包修订使用 `.1`、`.2` 等递增后缀。
模型为 `DeepSeek-V4.1-Flash-1017`，使用 TileLang、direct 权重加载和 DSpark 推测解码。
镜像来自 [Christopher Owen 的 spark-ds41f](https://github.com/christopherowen/spark-ds41f)，部署包参考了 [J-M-Recipes PR #84](https://github.com/J-M-Recipes/recipes/pull/84)。

### 部署要求

- 四台 DGX Spark GB10，Linux ARM64、Docker、Docker Compose v2、NVIDIA 容器运行时、Python 3.10+；主节点另需 SSH 客户端、`flock` 和 iproute2 提供的 `ss`。
- 主节点 root 用户可免密 SSH 到其余节点，主机密钥已受信任。
- 四台机器连接 200G RoCEv2 交换机，MTU 9000，每个节点的两个 HCA 功能配置在不同子网。四台机器的 `ETH_IF` 和 `IB_IF` 名称需一致，GID 索引可以不同。自动探测需要每台机器安装 iproute2 提供的 `ip` 命令。此版本不支持直连环形、三角形或 `CLUSTER_LINKS`。
- 四节点在同一绝对路径准备完整的 `DeepSeek-V4.1-Flash-1017`，包含 `config.json`、权重索引、全部索引引用的分片和 `encoding/`。模型目录以只读方式挂载到 `/models` 和 `/blobs`。
- 每节点启动前至少有 100 GiB 可用内存，没有其他 GPU 计算进程，具备 `/dev/infiniband` 及配置的 DRI 设备。

原部署包记录的宿主机环境为驱动 `580.178.04`、内核 `7.0.0-1025-nvidia`、4 KiB 页；本应用不修改内核、驱动或网络。
原包 README 的测量针对原版 checkpoint，不能作为 1017 的验证结果。本版本的 1017 推理、性能和硬件兼容性需在目标集群验证。

### 镜像准备

默认镜像为 `1panel/vllm:20261221-optimized-for-4-gb10-ds-v4.1-flash`，由每个节点根据 `IMAGE_PULL_POLICY` 自行处理：

- `if_not_present`（默认）：本地没有镜像时拉取，对应面板未勾选“拉取镜像”。
- `always`：实际启动集群前在四台节点分别拉取，对应面板勾选“拉取镜像”；主节点已运行时点击启动会直接跳过，更新镜像请执行重启。
- `never`：只使用本地镜像，任一节点缺失即失败。

仅更新应用商店列表或重启集群会保留当前镜像配置。在面板中升级应用版本时，目标版本的镜像地址会覆盖原有配置，包括自定义地址。若只需切换镜像，请先确认四个节点均可获取新镜像，再更新 `DSPARK_VLLM_IMAGE` 并重启集群。若 1Panel 镜像尚未同步，可先将该变量设为 `juilpark/spark-ds41f:1221-homelab-4167330a`。

主节点和三个工作节点并发准备镜像，各自使用自己的 Docker 登录凭据和网络配置拉取。脚本不从主节点传输镜像；等待全部节点完成后检查 Linux ARM64 平台和四节点镜像一致性，任一节点失败时不会创建推理容器。不再强制匹配原部署包的固定镜像 ID；ID 不同时按镜像层和运行配置比较内容。

本应用不包含镜像归档、模型或 JIT 缓存。离线部署时，在四台节点分别导入同一份镜像归档，将 `DSPARK_VLLM_IMAGE` 设为导入后的完整标签，并设置 `IMAGE_PULL_POLICY=never`。以下示例使用 `image.tar.zst` 和对应的校验文件：

```bash
sha256sum -c image.sha256
set -o pipefail
zstd -dc image.tar.zst | docker load
```

模型文件仍需提前准备。镜像拉取单节点超时为 3000 秒，镜像检查和其他普通子命令默认超时为 60 秒。面板启动和重启的总执行时限为一小时，包含镜像准备、预检和模型启动等待，停止和卸载为十分钟。

### 配置

应用表单提供镜像、模型目录、端口和 API Key，其余配置在应用目录 `.env` 中设置。

| 配置 | 默认值 | 含义 |
| --- | --- | --- |
| `CLUSTER_NODES` | `10.0.1.1,10.0.1.2,10.0.1.3,10.0.1.4` | 按 rank 顺序排列的四个不同 IPv4 地址 |
| `LOCAL_IP` | `10.0.1.1` | 主节点，必须是节点列表第一项 |
| `ETH_IF` | `enp1s0f0np0` | 主通信接口 |
| `IB_IF` | `rocep1s0f0,roceP2p1s0f0` | 两个 RoCE HCA，以逗号分隔 |
| `NCCL_IB_GID_AUTO` | `1` | 每台机器独立探测 RoCEv2 GID 索引，设为 `0` 切换到手动模式 |
| `GID_INDEX` | 空 | 手动模式下必填，四台机器共用同一数字索引 |
| `DRI_CARD` | `/dev/dri/by-path/pci-000f:01:00.0-card` | 宿主机 DRI 设备路径 |
| `MASTER_PORT` | `9999` | 分布式协调端口 |
| `DSPARK_VLLM_IMAGE` | `1panel/vllm:20261221-optimized-for-4-gb10-ds-v4.1-flash` | 镜像仓库地址及 tag，也可使用预先导入的本地标签 |
| `DSPARK_MODEL_HOST` | `/opt/1panel/ai/models/deepseek-ai/DeepSeek-V4.1-Flash-1017` | 四节点模型目录 |
| `DSPARK_MODEL_CONTAINER` | `/models` | 容器内模型目录 |
| `START_COMMAND` | 空 | 面板根据所选 Recipe、模型目录和端口生成的 vLLM 启动参数 |
| `VLLM_PORT` | `8000` | 主节点 API 端口 |
| `VLLM_API_KEY` | 空 | 非空时启用 API 鉴权 |
| `CONTAINER_NAME` | `vllm_node` | 面板部署时自动生成 |
| `WORKER_DIR` | `/opt/1pds41-tilelang` | 工作节点配置根目录，按项目名隔离 |
| `CACHE_ROOT` | `/opt/1pds41-tilelang/cache` | 缓存根目录，按容器名隔离 |
| `WAIT_ATTEMPTS` / `WAIT_SECONDS` | `200` / `15` | 就绪检查次数与失败后的等待间隔 |

节点地址、接口和设备路径需按实际机器修改。模型、设备、缓存路径使用不含空格或 Shell 特殊字符的绝对路径。
主节点监听 `0.0.0.0`，使用 host 网络；API 与协调端口不可相同或已被占用。

### GID 探测

每次实际启动或重启时，脚本分别扫描各节点两个 HCA 的活动以太网端口，保留与所属网卡 IPv4 匹配的 RoCEv2 条目。在本机所有活动端口的共同索引中，优先选取与 `ETH_IF` 和该节点 RoCE IP 匹配的最小索引，否则取最小共同索引。每个节点的结果同时用于 `NCCL_IB_GID_INDEX` 和 `SPARKNET_ROCE_GID_INDEX`，并按 rank 输出到启动日志。

自动模式忽略 `.env` 中的旧 `GID_INDEX`，探测结果不会写回文件。任一 HCA 没有活动端口或本机没有共同索引时，脚本会在停止现有容器前报错。可根据日志检查对应节点的 HCA、端口和 IPv4 配置。如需固定索引，设置 `NCCL_IB_GID_AUTO=0` 并填写 `GID_INDEX`，脚本会检查该索引在各节点的活动端口上是否均为 RoCEv2。

### 推理配置

在 1Panel 的 vLLM「Recipes」中同步模板，在四机部署表单选择 **DeepSeek-V4.1-Flash-1017 (4×GB10, 1M DSpark)**。可以修改模板的参数和环境变量，再生成 Compose 预览。TileLang 后端、DSpark 推测解码、上下文长度和并发数均由 Recipe 提供。

四机 Recipe 默认每次请求最多输入 128 张图片。已有部署会保留原来的启动参数。如需调整上限，请在启动命令中修改 `--limit-mm-per-prompt '{"image":128}'` 的 `image` 值并保存。

面板将共用启动参数写入 `START_COMMAND`，将模板环境变量写入 Compose 服务。集群脚本按 `CLUSTER_NODES` 的顺序注入各自的 IP 和 rank，四台使用同一主节点地址和协调端口，三个 worker 额外使用 `--headless`。

手动或离线部署时，可使用面板预览生成的 Compose 和环境文件，在主节点设置实际网络和模型路径后执行下方的生命周期脚本。模型参数须包含 `--nnodes 4`，容器内模型路径和监听端口须与部署配置一致。

### 生命周期

| 操作 | 命令 |
| --- | --- |
| 初始化 | `bash scripts/init.sh` |
| 启动 | `bash scripts/start.sh` |
| 停止 | `bash scripts/stop.sh` |
| 重启 | `bash scripts/restart.sh` |
| 卸载容器并清理远端配置 | `bash scripts/uninstall.sh` |

面板安装时调用初始化及启动脚本；手动首次启动也需先初始化。单独 `docker compose up` 只操作本机，不能完成集群部署。
脚本检查镜像、模型分片是否存在、设备、主接口 MTU、GID、可用内存、GPU 占用及主节点端口；不会验证所有权重文件的哈希，也不能替代跨节点 RoCE 连通性测试。
配置校验通过后，先在全部四个节点创建 `${CACHE_ROOT}/${CONTAINER_NAME}` 缓存目录；任一节点创建失败时，不启动容器。随后先启动三个工作节点，再启动主节点，等待主节点 `/health` 返回成功且工作节点仍运行。
首次冷启动需要编译内核，默认每 15 秒检查一次，最多 200 次，等待约 50 分钟，检查本身耗时另计。API Key 不影响 `/health` 检查。
配套 1Panel 的 GB10 启动、重启任务总超时为 2 小时，包含镜像拉取、部署及就绪等待；需同步更新后端，旧版后端仍受 1 小时上限约束。

点击启动时，主节点容器已运行则直接跳过，不操作任何节点；主节点处于暂停或重启中时提示异常。主节点未运行时，先停止三个工作节点上的本应用容器，再执行四节点预检，按工作节点、主节点的顺序统一启动并等待集群就绪，避免复用旧的工作节点进程。工作节点停止失败时，不继续启动。

点击重启时，先停止全部四节点，再按工作节点、主节点的顺序统一启动。修改配置、更新镜像或主节点仍运行但模型服务异常时，应执行重启；启动操作只根据主节点容器运行状态决定是否跳过，不代表模型服务已就绪。启动失败保留容器并输出各节点近期日志。停止和卸载只处理有当前 Compose 项目及服务标签的容器，同名外部容器会被拒绝操作。
停止后，四个节点都保留容器及其 Docker 日志。启动或重启时，配置或镜像变化可能触发容器重建，原容器的日志随之删除。
卸载删除四个节点的容器和工作节点上当前项目的 Compose 配置，保留模型、镜像与缓存。缓存位于各节点 `${CACHE_ROOT}/${CONTAINER_NAME}`，重启不会清空。
主机重启后等待四节点恢复，再通过重启操作协调拉起。修改节点地址、项目名、容器名或工作目录前，先使用旧配置停止并清理旧部署。

### 来源与许可

应用生命周期脚本沿用现有四 GB10 应用，保留其 MIT `LICENSE`。
镜像及运行参数来源为 [spark-ds41f](https://github.com/christopherowen/spark-ds41f)（Apache-2.0）；镜像内依赖遵循各自上游许可证。本应用不包含上游源码或模型权重。
