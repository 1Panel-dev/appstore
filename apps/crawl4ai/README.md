## 产品介绍

**Crawl4AI** 是一款开源的、对大语言模型 (LLM) 友好的网页爬虫与抓取工具。它将网页转换为干净的 Markdown 和结构化数据，为 AI 智能体、RAG 与数据提取场景提供高质量输入。

## 主要功能

- **LLM 友好的输出**：智能 Markdown，保留标题、表格、代码块与引用链接，并提供过滤策略去除导航与页脚等噪声。
- **结构化数据提取**：支持 CSS/LLM 抽取策略、深度爬取（BFS/DFS）、动态页面执行 JavaScript，以及截图与 PDF 导出。
- **REST API 与 MCP**：提供 /crawl、/md、/html、/screenshot、/pdf 等端点，并通过 SSE / WebSocket 暴露 MCP 供智能体调用。
- **监控面板与 Playground**：内置 /dashboard 监控面板与 /playground 交互式调试界面，支持 Prometheus 指标与健康检查。

## 配置和使用说明

> Crawl4AI 支持使用 LLM 提取页面内容，若要启用此功能，请编辑应用目录下的 `llm.env` 文件，取消注释并填入对应的密钥（默认全部注释）。修改 `llm.env` 后需要重建容器才能生效。

```bash
export CRAWL4AI_API_TOKEN="<你的 crawl4ai api token>"
```

Crawl4AI 容器已经是一个 MCP Server。查看它暴露的工具

```bash
curl -H "Authorization: Bearer $CRAWL4AI_API_TOKEN" \
  https://crawl4ai.example.com/mcp/schema
```

将 Crawl4AI 注册为智能体的 MCP

1. Claude Code

```bash
claude mcp add --transport sse crawl4ai \
  -H "Authorization: Bearer $CRAWL4AI_API_TOKEN" \
  https://crawl4ai.example.com/mcp/sse
```

2. VS Code

```bash
code --add-mcp '{"name":"crawl4ai","type":"sse","url":"https://crawl4ai.example.com/mcp/sse","headers":{"Authorization":"Bearer ${env:CRAWL4AI_API_TOKEN}"}}'
```

3. 通用 SSE 配置

```json
{
  "mcpServers": {
    "crawl4ai": {
      "url": "https://crawl4ai.example.com/mcp/sse",
      "headers": {
        "Authorization": "Bearer <你的 crawl4ai api token>"
      }
    }
  }
}
```
