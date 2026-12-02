## 产品介绍

CrossDesk Server 为自建 CrossDesk 远程桌面提供设备注册、在线状态和会话信令。两个客户端会先尝试 P2P 直连，无法直连时通过随应用安装的 Coturn 中继音视频和数据。

## 安装

本应用使用 Docker Compose 的 `include` 功能，需要 Compose 2.20.3 或更高版本。

1. 填写客户端能访问的公网 IPv4 地址，以及 Coturn 可以绑定的本机网卡 IPv4 地址。公网地址直接配置在网卡上时，两项可填相同值。
2. 分别运行两次 `openssl rand -hex 32`，把两个不同的结果分别填入 TURN 共享密钥和 nonce 密钥。备份这两项并在升级时保留。
3. 使用以下默认端口时，在主机防火墙及云安全组放行表中流量。服务使用主机网络，选择自定义端口时按实际值放行，并为每个实例选择独立的监听端口和中继范围。

| 用途 | 默认端口 | 协议 |
| --- | --- | --- |
| 信令、状态接口和管理后台 | 9099 | TCP |
| STUN/TURN | 3478 | TCP 和 UDP |
| TURN 媒体中继 | 50000–60000 | UDP |

需要管理后台时，同时填写管理员账号和密码，然后使用浏览器访问 `https://服务器公网IP:9099/admin`。两项均留空时后台关闭。修改信令端口后，客户端和后台地址也使用新端口。

## 连接客户端

从应用安装目录取出 `data/certs/api.crossdesk.cn_root.crt`，将这份根证书导入控制端和被控端的系统信任库。首次启动生成的证书覆盖安装时填写的公网 IP；使用域名时需配置匹配的证书链和私钥。

在两端打开 **设置 → 常规 → 自建服务配置**，填写同一服务器地址和信令端口，启用并保存设置。确认两端上线后使用被控端显示的 ID 和密码连接。

## 数据与备份

`data/db/` 存放 SQLite 数据库，`data/certs/` 存放证书和私钥。`logs/` 存放业务日志，`logs/coturn/` 存放中继日志。升级前备份应用配置和数据目录。客户端只需导入根证书，私钥和 TURN 密钥保存在服务端。

[部署与证书配置](https://github.com/kunkundi/crossdesk-server/blob/HEAD/docs/DEPLOYMENT.md) · [运维与升级](https://github.com/kunkundi/crossdesk-server/blob/HEAD/docs/OPERATIONS.md)
