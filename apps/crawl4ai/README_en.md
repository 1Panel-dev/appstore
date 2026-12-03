## Introduction

**Crawl4AI** is an open-source, LLM-friendly web crawler and scraper. It turns web pages into clean Markdown and structured data, providing high-quality input for AI agents, RAG, and data extraction workflows.

## Features

- **LLM-ready output**: Smart Markdown preserving headings, tables, code, and citation links, with filters that remove menus and footers.
- **Structured data extraction**: CSS and LLM extraction strategies, deep crawling (BFS/DFS), JavaScript execution on dynamic pages, plus screenshots and PDF export.
- **REST API and MCP**: Endpoints such as /crawl, /md, /html, /screenshot, and /pdf, plus MCP over SSE and WebSocket for agent integration.
- **Dashboard and playground**: Built-in /dashboard and /playground, with Prometheus metrics and a health check endpoint.
- **Token-secured access**: Since 0.9 every endpoint requires CRAWL4AI_API_TOKEN; a random token is generated automatically at install time.

## Configuration and usage

> Crawl4AI can use an LLM to extract page content. To enable this feature, edit the `llm.env` file in the app directory, uncomment the keys you use and fill them in (all examples are commented out by default). Rebuild the container after changing `llm.env` for the changes to take effect.

```bash
export CRAWL4AI_API_TOKEN="<your Crawl4AI API token>"
```

The Crawl4AI container is already an MCP server. View the tools it exposes:

```bash
curl -H "Authorization: Bearer $CRAWL4AI_API_TOKEN" \
  https://crawl4ai.example.com/mcp/schema
```

Register Crawl4AI as an MCP server for your agent:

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

3. Generic SSE configuration

```json
{
  "mcpServers": {
    "crawl4ai": {
      "url": "https://crawl4ai.example.com/mcp/sse",
      "headers": {
        "Authorization": "Bearer <your Crawl4AI API token>"
      }
    }
  }
}
```
