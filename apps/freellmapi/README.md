## 产品介绍

FreeLLMAPI 将 Google、Groq、Cerebras、Mistral、OpenRouter、GitHub Models、Cohere、Cloudflare、HuggingFace、Z.ai (Zhipu)、Ollama、Kilo、Pollinations、LLM7、OVH AI Endpoints、OpenCode Zen、AI Horde 等 LLM 厂商的免费层，以及任意 OpenAI 兼容的自定义端点，统一在一个 OpenAI 兼容的 `/v1` 接口后面，提供商密钥使用 AES-256-GCM 加密存储。路由器会按请求挑选最合适的模型，遇到 429 / 5xx / 超时时自动跳到备用模型，并对每个 key 维护 RPM / RPD / TPM / TPD 用量计数，确保不会超出免费层额度。

只适合个人实验 / 学习使用，不建议作为生产后端。

## 主要功能

- **OpenAI 兼容**：支持 `POST /v1/chat/completions`、`GET /v1/models`、`POST /v1/completions`、`POST /v1/embeddings`、`POST /v1/images/generations`、`POST /v1/audio/speech` 等接口；额外提供 `POST /v1/responses` 和 Anthropic 兼容的 `POST /v1/messages` (含 `/v1/messages/count_tokens`)，可与 Claude Code、官方 Anthropic SDK、OpenAI SDK、LangChain、LlamaIndex、Continue 等客户端直接对接。
- **智能路由 + 自动故障转移**：选择最高优先级且健康的模型，遇到 429 / 5xx 自动冷却并重试下一个模型，最多 20 次。
- **每个 Key 的速率追踪**：RPM / RPD / TPM / TPD 计数器，路由器始终选择额度内的 Key。
- **粘性会话**：多轮对话在 30 分钟内持续使用同一模型，避免中途切换造成的幻觉尖峰。
- **加密密钥存储**：所有提供商 API Key 使用 AES-256-GCM 加密后写入 SQLite；统一的 `freellmapi-...` bearer token 用于调用方鉴权。
- **自动模型目录更新**：每天两次从 freellmapi.co 拉取签名后的目录，免费版获得新模型的时间是发布 30 天后，Premium 订阅 ($19/年) 则在模型发布当天即可获得。
- **管理面板**：基于 React + Vite 的 Keys、Playground、Analytics 页面，支持暗黑模式；首次访问会引导创建邮箱 + 密码账户 (scrypt 哈希)。
- **声明式启动配置**：可通过 `FREEAPI_CONFIG_JSON` 或 `FREEAPI_CONFIG_PATH` 注入 JSON 配置，幂等地管理 Key、自定义提供商、模型编辑、回退链和路由策略。
- **可选加密备份**：支持本地文件或 HTTP(S) 目标的 SQLite 加密备份，启动时若数据库文件缺失会先从备份还原。

## 使用方法

1. 部署完成后访问 Web UI 端口（默认 `3001`），创建管理员邮箱和密码；若表单要求填写 Setup code，请从容器日志中查看 `First-run setup code: ...` 并填入。
2. 进入 **Keys** 页面，添加要启用的提供商 Key（例如 Groq、Google Gemini、Cerebras 等）。
3. 在 **Fallback Chain** 中调整回退顺序，并在 Keys 页面顶部复制你的统一 API Key (`freellmapi-...`)，客户端将 `base_url` 指向 `http://<服务器IP>:3001/v1` 即可使用。

## 注意事项

- **加密密钥与数据需一并保留**：首次安装会自动生成 64 位十六进制 `ENCRYPTION_KEY` 并写入 `.env`。升级和备份时务必保留 `data/` 目录及 `.env` 中的该密钥，否则已加密的提供商 Key 将无法解密。
- **仅用于可信网络**：该代理为单用户设计，没有多租户认证；请通过可信网络或反向代理访问，并遵循各提供商的免费额度使用条款，不要作为对外服务或商业后端。
