## Introduction

FreeLLMAPI aggregates the free tiers of Google, Groq, Cerebras, Mistral, OpenRouter, GitHub Models, Cohere, Cloudflare, HuggingFace, Z.ai (Zhipu), Ollama, Kilo, Pollinations, LLM7, OVH AI Endpoints, OpenCode Zen, AI Horde, plus any custom OpenAI-compatible endpoint, behind a single OpenAI-compatible `/v1` API. Provider keys are stored encrypted with AES-256-GCM. The router picks the best available model for each request, falls over to the next provider when one is rate-limited, and tracks per-key usage so you stay under every free-tier cap.

Designed for personal experimentation and learning — not recommended as a production backend.

## Features

- **OpenAI-compatible**: `POST /v1/chat/completions`, `GET /v1/models`, `POST /v1/completions`, `POST /v1/embeddings`, `POST /v1/images/generations`, `POST /v1/audio/speech`, plus `POST /v1/responses` and Anthropic-compatible `POST /v1/messages` (and `/v1/messages/count_tokens`). Works with the official OpenAI / Anthropic SDKs, LangChain, LlamaIndex, Continue, Claude Code, and more.
- **Smart routing + automatic failover**: chooses the highest-priority healthy model; on 429 / 5xx / timeout it puts the key on cooldown and retries the next model in the fallback chain (up to 20 attempts).
- **Per-key rate tracking**: RPM / RPD / TPM / TPD counters so the router always picks a key under its caps.
- **Sticky sessions**: multi-turn conversations keep talking to the same model for 30 minutes to avoid mid-conversation hallucination spikes.
- **Encrypted key storage**: provider API keys are encrypted with AES-256-GCM before hitting SQLite; clients authenticate with a single `freellmapi-...` bearer token.
- **Self-updating model catalog**: the router pulls a signed catalog from freellmapi.co twice a day. Free installs get each new model 30 days after it ships; Premium ($19/yr) gets it on day one.
- **Admin dashboard**: React + Vite UI for managing keys, the fallback chain, and inspecting analytics. Dark mode included.
- **Declarative startup config**: `FREEAPI_CONFIG_JSON` or `FREEAPI_CONFIG_PATH` injects an idempotent JSON config that manages keys, custom providers, model edits, fallback chains, and routing strategy on every boot.
- **Optional encrypted backups**: local file or HTTP(S) target SQLite backups; on startup the backup is restored if the DB file is missing.

## Usage

1. After deployment, open the Web UI port (default `3001`) and create an admin email and password. If the form asks for a Setup code, read `First-run setup code: ...` from the container logs and enter it.
2. Open the **Keys** page and add the provider keys you want to enable (e.g. Groq, Google Gemini, Cerebras).
3. Reorder the **Fallback Chain** and copy your unified API key (`freellmapi-...`) from the Keys page header; point your client's `base_url` to `http://<server-ip>:3001/v1`.

## Important notes

- **Keep the encryption key and data together**: the first install automatically generates a 64-character hex `ENCRYPTION_KEY` in `.env`. Keep the `data/` directory and this key across upgrades and backups, otherwise existing encrypted provider keys cannot be decrypted.
- **Trusted networks only**: this proxy is single-user with no multi-tenant authentication. Access it through a trusted network or reverse proxy, respect each provider's free-tier ToS, and do not use it as a public service or paid production backend.
