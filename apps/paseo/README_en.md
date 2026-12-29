## Introduction

**Paseo** is an open-source agentic development environment that orchestrates Claude Code, Codex, Copilot, OpenCode, Pi, and other coding agents in one interface, with parallel worktrees and a self-hosted web UI.

## Features

- **Parallel Agents**: Run many agents at once, each in its own worktree.
- **Built-in Orchestration**: Agents can create worktrees, launch other agents, and talk to them across providers.
- **Multi-provider**: Use Claude Code, Codex, Copilot, OpenCode, Pi, and more through the same interface.
- **Self-hosted and Privacy-first**: Agents run on your machine with no telemetry or forced login, with a bundled browser web UI.

## Configuration and Usage

1. Connect to the Host

   - You can connect to the host using its IP address and port. The IP address must be reachable from the client. For example, if Paseo is running on a remote host, you need to enter its public IP address.
   - If you have configured a domain name, you can connect using the domain instead. The configuration is shown in the image below.

   ![](https://im.gurl.eu.org/file/AgACAgEAAxkDAAECEUprL0QrLKmt4isAATeTxlzbJZ1lTBMAApAOaxt0mXhF3VCEuj6DosgBAAMCAAN4AAM9BA.png)

2. Install Agents

   > The app package configures npm's global install location as a directory mounted on the host and adds it to the container's PATH environment variable. Installing agents with npm is recommended, so that you don't need to reinstall them after the container is recreated, and so that Paseo can detect them.

   Paseo supports multiple coding agent providers, but it does not install the agents for you. It only links to each agent's installation documentation, and you need to install them manually.

   Enter the Paseo container. Before performing any other action, switch to the `paseo` user with the command below:

   ```bash
   su - paseo
   ```

   Then run the provider's install and login commands.
