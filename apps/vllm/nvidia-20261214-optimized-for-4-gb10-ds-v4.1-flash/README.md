## 四台 GB10 部署 DeepSeek-V4.1-Flash-1214

在 1Panel 的 vLLM 部署页选择 `nvidia-20261214-optimized-for-4-gb10-ds-v4.1-flash`，按 rank 填写各节点的 RoCE IPv4。rank 0 是主节点，其余为 worker。

本版本将上游 `spark-ds41f-1214` 发布（candidate-83）接入 1Panel 四节点生命周期管理，生命周期脚本沿用 `20261107` 版本。
应用版本 `20261214` 对应上游 `spark-ds41f:1214` 发布标识，采用 `YYYYMMDD` 日期格式，不代表 vLLM 官方版本号。同一日期版本的打包修订使用 `.1`、`.2` 等递增后缀。
模型为 `DeepSeek-V4.1-Flash-1214`，基于 vLLM 0.35（`f07ca06331e1`），使用 TileLang、direct 权重加载和 DSpark 推测解码。
镜像来自 [Christopher Owen 的 spark-ds41f](https://github.com/christopherowen/spark-ds41f) tag `spark-ds41f-1214`，运行参数取自其 `tp4-switched` 形态。

`DeepSeek-V4.1-Flash-1214` 不能使用 `20261107` 版本的镜像：两者 Engram 张量形状和字节数相同，旧镜像按文件名和大小复用 `/cache` 中已打包的 Engram 表，会静默使用 1017 的表；1214 的 `encoding/` 新增 8 个 GUI 定位控制符，需要新镜像的分词器。1214 镜像按权重内容为 Engram 缓存生成指纹，切换权重后自动重新打包。

### 部署要求

- 四台 DGX Spark GB10，Linux ARM64、Docker、Docker Compose v2、NVIDIA 容器运行时、Python 3.10+；主节点另需 SSH 客户端、`flock` 和 iproute2 提供的 `ss`。
- 主节点 root 用户可免密 SSH 到其余节点，主机密钥已受信任。
- 四台机器连接 200G RoCEv2 交换机，MTU 9000，每个节点的两个 HCA 功能配置在不同子网，接口名和 GID 配置一致。此版本不支持直连环形、三角形或 `CLUSTER_LINKS`。
- 四节点在同一绝对路径准备完整的 `DeepSeek-V4.1-Flash-1214`，包含 `config.json`、权重索引、全部索引引用的分片和 `encoding/`。模型目录以只读方式挂载到 `/models` 和 `/blobs`。
- 每节点启动前至少有 100 GiB 可用内存，没有其他 GPU 计算进程，具备 `/dev/infiniband` 及配置的 DRI 设备。

原部署包记录的宿主机环境为驱动 `580.178.04`、内核 `7.0.0-1025-nvidia`、4 KiB 页；本应用不修改内核、驱动或网络。
上游 `spark-ds41f-1214` 为快速发布，未针对 1214 重新运行完整基准。本版本已在四台 GB10（内核 6.17.0-1022-nvidia，200G RoCE 交换机）上完成部署、推理与压测验证。

### 镜像准备

默认镜像为 `1panel/vllm:20261214-optimized-for-4-gb10-ds-v4.1-flash`，由每个节点根据 `IMAGE_PULL_POLICY` 自行处理：

- `if_not_present`（默认）：本地没有镜像时拉取，对应面板未勾选“拉取镜像”。
- `always`：实际启动集群前在四台节点分别拉取，对应面板勾选“拉取镜像”；主节点已运行时点击启动会直接跳过，更新镜像请执行重启。
- `never`：只使用本地镜像，任一节点缺失即失败。

该 1Panel 镜像尚待发布，应用目录和默认镜像名称的调整不代表镜像已可拉取。发布前可按上游步骤自行构建 `spark-ds41f:1214`（构建不需要 GPU，可在 ARM64 主机上完成）：

```bash
git clone --branch spark-ds41f-1214 https://github.com/christopherowen/spark-ds41f.git
cd spark-ds41f
cp config/examples/nodes-switched.json config/nodes-switched.local.json   # 按实际 IP 和 roce_subnets 修改
echo '{"shape":"tp4-switched"}' > config/site.json
bin/spark build prepare
bin/spark --cluster-config config/cluster.json build image   # 打印 docker buildx 命令，按主机内存填写编译并发后执行
```

构建结果的 `local.spark-ds41f.*.tree` 标签应与上游 `releases/spark-ds41f-1214/cluster.json` 一致。将 `DSPARK_VLLM_IMAGE` 设置为该本地标签并设置 `IMAGE_PULL_POLICY=never` 时，需在四台节点预先导入同一镜像：

```bash
docker save spark-ds41f:1214 > spark-ds41f-1214.tar
sha256sum spark-ds41f-1214.tar > spark-ds41f-1214.tar.sha256
# 每台节点
sha256sum -c spark-ds41f-1214.tar.sha256 && docker load -i spark-ds41f-1214.tar
```

主节点和三个工作节点并发准备镜像，各自使用自己的 Docker 登录凭据和网络配置拉取。脚本不从主节点传输镜像；等待全部节点完成后检查 Linux ARM64 平台和四节点镜像一致性，任一节点失败时不会创建推理容器。

模型文件仍需提前准备。镜像拉取单节点超时为 3000 秒，镜像检查和其他普通子命令默认超时为 60 秒。面板启动和重启的总执行时限为一小时，包含镜像准备、预检和模型启动等待，停止和卸载为十分钟。

### 配置

应用表单提供镜像、模型目录、端口和 API Key，其余配置在应用目录 `.env` 中设置。

| 配置 | 默认值 | 含义 |
| --- | --- | --- |
| `CLUSTER_NODES` | `10.0.1.1,10.0.1.2,10.0.1.3,10.0.1.4` | 按 rank 顺序排列的四个不同 IPv4 地址 |
| `LOCAL_IP` | `10.0.1.1` | 主节点，必须是节点列表第一项 |
| `ETH_IF` | `enp1s0f0np0` | 主通信接口 |
| `IB_IF` | `rocep1s0f0,roceP2p1s0f0` | 两个 RoCE HCA，以逗号分隔 |
| `GID_INDEX` | `3` | RoCEv2 GID 索引，供预检和 NCCL 使用 |
| `ROCE_SUBNETS` | `{"rocep1s0f0":"10.0.1.0/24","roceP2p1s0f0":"10.0.2.0/24"}` | 每个 HCA 所在子网，sparknet 据此查找 RoCEv2 GID；sparknet 0.5.0 起不再读取 `SPARKNET_ROCE_GID_INDEX`，设置该变量会导致启动失败 |
| `DRI_CARD` | `/dev/dri/by-path/pci-000f:01:00.0-card` | 宿主机 DRI 设备路径 |
| `MASTER_PORT` | `9999` | 分布式协调端口 |
| `DSPARK_VLLM_IMAGE` | `1panel/vllm:20261214-optimized-for-4-gb10-ds-v4.1-flash` | 镜像仓库地址及 tag，也可使用预先导入的本地标签 |
| `DSPARK_MODEL_HOST` | `/opt/1panel/ai/models/deepseek-ai/DeepSeek-V4.1-Flash-1214` | 四节点模型目录 |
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

### 推理配置

在 1Panel 的 vLLM「Recipes」中同步模板，在四机部署表单选择 **DeepSeek-V4.1-Flash-1214 (4×GB10, 1M DSpark)**。可以修改模板的参数和环境变量，再生成 Compose 预览。TileLang 后端、DSpark 推测解码、上下文长度和并发数均由 Recipe 提供。

1214 Recipe 默认每次请求最多输入 67 张图片（上游 1214 的取值）。如需调整上限，请在启动命令中修改 `--limit-mm-per-prompt '{"image":67}'` 的 `image` 值并保存。

面板将共用启动参数写入 `START_COMMAND`，将模板环境变量写入 Compose 服务。集群脚本按 `CLUSTER_NODES` 的顺序注入各自的 IP 和 rank，四台使用同一主节点地址和协调端口，三个 worker 额外使用 `--headless`。

手动或离线部署时，可使用面板预览生成的 Compose 和环境文件，在主节点设置实际网络和模型路径后执行下方的生命周期脚本。模型参数须包含 `--nnodes 4`，容器内模型路径和监听端口须与部署配置一致。

### 生命周期

| 操作 | 命令 |
| --- | --- |
| 初始化 | `bash scripts/init.sh` |
| 启动 | `bash scripts/start.sh` |
| 停止 | `bash scripts/stop.sh` |
| 重启 | `bash scripts/restart.sh` |
| 停止并清理远端配置 | `bash scripts/uninstall.sh` |

面板安装时调用初始化及启动脚本；手动首次启动也需先初始化。单独 `docker compose up` 只操作本机，不能完成集群部署。
脚本检查镜像、模型分片是否存在、设备、主接口 MTU、GID、可用内存、GPU 占用及主节点端口；不会验证所有权重文件的哈希，也不能替代跨节点 RoCE 连通性测试。
配置校验通过后，先在全部四个节点创建 `${CACHE_ROOT}/${CONTAINER_NAME}` 缓存目录；任一节点创建失败时，不启动容器。随后先启动三个工作节点，再启动主节点，等待主节点 `/health` 返回成功且工作节点仍运行。
首次冷启动需要编译内核，默认每 15 秒检查一次，最多 200 次，等待约 50 分钟，检查本身耗时另计。API Key 不影响 `/health` 检查。
配套 1Panel 的 GB10 启动、重启任务总超时为 2 小时，包含镜像拉取、部署及就绪等待；需同步更新后端，旧版后端仍受 1 小时上限约束。

点击启动时，主节点容器已运行则直接跳过，不操作任何节点；主节点处于暂停或重启中时提示异常。主节点未运行时，先停止三个工作节点上的本应用容器，再执行四节点预检，按工作节点、主节点的顺序统一启动并等待集群就绪，避免复用旧的工作节点进程。工作节点停止失败时，不继续启动。

点击重启时，先停止全部四节点，再按工作节点、主节点的顺序统一启动。修改配置、更新镜像或主节点仍运行但模型服务异常时，应执行重启；启动操作只根据主节点容器运行状态决定是否跳过，不代表模型服务已就绪。启动失败保留容器并输出各节点近期日志。停止和卸载只处理有当前 Compose 项目及服务标签的容器，同名外部容器会被拒绝操作。
卸载删除工作节点上当前项目的 Compose 配置，保留模型、镜像与缓存。缓存位于各节点 `${CACHE_ROOT}/${CONTAINER_NAME}`，重启不会清空。
主机重启后等待四节点恢复，再通过重启操作协调拉起。修改节点地址、项目名、容器名或工作目录前，先使用旧配置停止并清理旧部署。

### 来源与许可

应用生命周期脚本沿用现有四 GB10 应用，保留其 MIT `LICENSE`。
镜像及运行参数来源为 [spark-ds41f](https://github.com/christopherowen/spark-ds41f)（Apache-2.0）；镜像内依赖遵循各自上游许可证。本应用不包含上游源码或模型权重。
