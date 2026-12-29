## 产品介绍

**Paseo** 是一款开源智能体开发环境，通过一个界面编排 Claude Code、Codex、Copilot、OpenCode、Pi 等多种编程智能体，在独立 worktree 中并行运行，并提供自托管 Web UI。

## 主要功能

- **并行智能体**：每个智能体运行在独立的 worktree 中，可同时推进多个任务。
- **内置编排**：智能体可创建 worktree、启动其他智能体并与之协作，支持跨提供商。
- **多提供商支持**：统一使用 Claude Code、Codex、Copilot、OpenCode、Pi 等编程智能体。
- **自托管与隐私优先**：智能体运行在自己的机器上，无遥测与强制登录，可直接在浏览器中访问守护进程。

## 配置和使用说明

1. 连接主机

   - 可以通过 ip 地址与端口连接到主机，ip 地址需要能被客户端访问到。例如 Paseo 位于远程主机时，你需要填写公网 ip 地址。
   - 如果配置了域名，可以使用域名连接，配置方法如下图

   ![](https://im.gurl.eu.org/file/AgACAgEAAxkDAAECEUdrL0La96MThvtLr7tlBGrbKgz71gACjQ5rG3SZeEX84wPvtVJfegEAAwIAA3gAAz0E.png)

2. 安装智能体

   > 应用包已将 npm 的全局安装位置配置为挂载在宿主机中的目录，并将其加入到容器的 PATH 环境变量。推荐使用 npm 安装智能体，以确保重建容器后无需重新安装智能体，以及避免 Paseo 识别不到智能体。

   Paseo 支持多种编程智能体提供商，但是它并不会自动帮你安装智能体，它只会跳转到对应的智能体安装文档，你需要手动安装。

   进入 Paseo 的容器，在进行任何操作之前，请先使用下方的命令将用户切换为 `paseo`

   ```bash
   su - paseo
   ```

   然后再执行提供商的安装与登录命令。
