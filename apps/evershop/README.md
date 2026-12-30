## 产品介绍

EverShop 是一款基于 Node.js、TypeScript、React 与 GraphQL 构建的现代开源电商系统。它采用模块化架构与 React 服务端渲染，提供可扩展的管理后台与主题化前台商店，开发者可在不改动核心代码的情况下扩展功能、定制界面。需搭配 PostgreSQL 13 及以上版本运行。

## 主要功能

- 商品目录：商品、分类、属性、集合、商品搜索与推荐
- 购物车与结算：购物车、多国家/地区配送区域与运费方式、包裹拆分、支付方式注册，内置 Stripe、PayPal、货到付款等支付模块
- 订单履约：订单管理、多批次发货、承运商与运单标签、支付与配送状态跟踪
- 客户与营销：客户账户与地址、JWT 身份认证、优惠券与折扣规则、促销落地页
- 内容与页面：CMS 自定义页面、文件存储、可视化页面构建器、博客文章与评论
- 系统设置：税费类别与计算、店铺配置、元字段、站点地图、URL 重定向与限流
- 开发与扩展：可扩展 React 管理后台、GraphQL API、主题系统与模块扩展机制
- 多语言：运行时加载翻译目录，支持中文等多种语言的店铺界面

## 配置和使用说明

> 配置在容器启动时读取；修改配置文件后需重启容器，安装或更新主题与扩展后还需在容器内执行 `cd /app && npm run build` 编译构建产物再重启。生产模式下主题或扩展缺少 `dist/` 目录会导致应用启动失败。

应用安装目录下的以下目录已挂载到容器对应路径，可直接操作宿主机文件：

| 宿主机内路径 | 容器内路径 | 说明 |
| --- | --- | --- |
| `app/config` | `/app/config` | 配置文件目录 |
| `app/extensions` | `/app/extensions` | 扩展目录 |
| `app/media` | `/app/media` | 本地上传文件存储目录 |
| `app/public` | `/app/public` | 公开静态文件与站点地图目录 |
| `app/themes` | `/app/themes` | 主题目录 |
| `app/translations` | `/app/translations` | 翻译目录 |

### 安装主题

> 只要安装或启用了主题、扩展，重建容器之后，都必须在容器内重新执行 `cd /app && npm run build` 并重启容器。

你可以从 [Themes — EverShop Marketplace](https://marketplace.evershop.io/themes) 获取主题。

推荐优先使用主题激活命令安装：它会按主题清单文件 `theme.json`（需包含 `widgets` 与 `placements` 数组）安装组件与展示位，并自动将主题名写入 `app/config/default.json`（容器内 `/app/config/default.json`，默认配置文件）。激活命令本身不会执行应用构建，需紧接着执行 `cd /app && npm run build`，将主题页面与组件编译进构建产物 `/app/.evershop/build`。

1. 将主题放到 `app/themes/<主题名>/`，主题根目录需包含 `theme.json` 与预编译产物目录 `dist/`（生产模式必需）。
2. 在容器内 `/app` 目录依次执行激活与构建，`--yes` 用于跳过激活后的构建提示：

   ```bash
   cd /app && npm run theme:active -- <主题名> --yes && npm run build
   ```

   也可从宿主机直接进入容器执行：

   ```bash
   docker exec -it <容器名> sh -c "cd /app && npm run theme:active -- <主题名> --yes && npm run build"
   ```

3. 若主题仅有源码尚未编译，需先按主题自身的编译命令在主题目录内生成 `dist/`，否则生产模式启动失败。
4. 重启容器使配置与构建结果生效。

常用主题命令（均在容器内 `/app` 目录执行）：

| 命令 | 说明 |
| --- | --- |
| `npm run theme:active -- <主题名> --yes && npm run build` | 激活主题、安装主题内容并编译应用构建产物（推荐） |
| `npm run theme:active -- <主题名> --dry-run` | 预览主题内容安装差异，不实际写入 |
| `npm run theme:active -- <主题名> --content-only --yes` | 仅安装主题内容，不切换当前激活主题 |
| `npm run theme:create` | 交互式创建新主题骨架 |
| `npm run build` | 编译前端、扩展与主题产物，更新 `/app/.evershop/build` |
| `npx evershop theme:status [主题名]` | 查看已安装主题内容与激活状态，带主题名时预览清单差异 |
| `npx evershop theme:uninstall <主题名> --yes` | 卸载指定主题的内容（组件、展示位等） |
| `npx evershop theme:export-content <主题名> <版本>` | 将当前主题内容导出到 `theme.json` |

### 安装扩展

> 只要安装或启用了主题、扩展，重建容器之后，都必须在容器内重新执行 `cd /app && npm run build` 并重启容器。

你可以从 [Extensions — EverShop Marketplace](https://marketplace.evershop.io/extensions) 获取扩展；自托管扩展从账户订单下载 `.tgz` 安装包（始终为最新版本），也可使用官方 npm 包（如 `@evershop/product_review`）。扩展没有类似 `theme:active` 的安装命令，安装方式为「放置文件 + 注册配置 + 构建 + 重启」。

1. 将扩展包解压到 `app/extensions/<扩展名>/`（`--strip-components=1` 用于去掉压缩包顶层的 `package/` 目录）：

   ```bash
   mkdir -p app/extensions/<扩展名>
   tar -xzf <扩展包>.tgz -C app/extensions/<扩展名> --strip-components=1
   ```

   解压后确认扩展目录内包含预编译产物目录 `dist/`（生产模式必需）；若只有 `src/`，需先按扩展自身的编译命令（如 `npm run compile`）生成 `dist/`，否则应用启动失败。

2. 在 `app/config/default.json` 的 `system.extensions` 列表中启用扩展，其中 `resolve`（解析路径）为相对容器 `/app` 的路径，`priority` 数值越小优先级越高：

   ```json
   {
     "system": {
       "extensions": [
         {
           "name": "<扩展名>",
           "resolve": "extensions/<扩展名>",
           "enabled": true,
           "priority": 10
         }
       ]
     }
   }
   ```

   多个扩展追加到同一数组；`resolve` 不要写成 `/app/extensions/...`。若使用官方 npm 包并装在容器 `/app/node_modules` 内，则写 `"resolve": "node_modules/@evershop/<包名>"`，但容器内安装的包在容器重建后会丢失。

3. 在容器内 `/app` 目录执行构建，将扩展的页面与组件编译进构建产物：

   ```bash
   cd /app && npm run build
   ```

   也可从宿主机直接进入容器执行：

   ```bash
   docker exec -it <容器名> sh -c "cd /app && npm run build"
   ```

4. 重启容器使配置与构建结果生效。

   部分扩展需要环境变量（例如 Resend Email 需要 `RESEND_API_KEY`），可在 `docker-compose.yml` 的 `environment` 中注入后重启容器。由于本应用未挂载 `/app/.evershop/build`，容器重建后扩展的后台与前台界面会退回默认构建，需重新执行一次 `npm run build`；扩展文件与配置因 `app/extensions` 和 `app/config` 已挂载而保留，服务端逻辑（迁移、路由、订阅者等）仍会正常加载。
