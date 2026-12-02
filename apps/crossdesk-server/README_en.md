## Introduction

CrossDesk Server provides device registration, presence and session signaling for self-hosted CrossDesk remote desktops. Clients first try a direct P2P connection. The included Coturn service relays media and data when a direct connection is unavailable.

## Installation

This package uses Docker Compose `include` and requires Compose 2.20.3 or later.

1. Enter the public IPv4 address that clients can reach and the IPv4 address of a local network interface that Coturn can bind to. Use the same value if the public address is assigned directly to the interface.
2. Run `openssl rand -hex 32` twice. Enter one result as the TURN shared secret and the other as the nonce secret. Back up both values and keep them across upgrades.
3. Allow the following traffic through the host firewall and cloud security group. Both services use host networking. When changing the defaults, open the configured ports and use distinct listener ports and relay ranges for each instance.

| Purpose | Default port | Protocol |
| --- | --- | --- |
| Signaling, status and admin dashboard | 9099 | TCP |
| STUN/TURN | 3478 | TCP and UDP |
| TURN media relay | 50000–60000 | UDP |

To enable the admin dashboard, set both the admin username and password and open `https://PUBLIC_IP:9099/admin`. Leave both blank to keep the dashboard disabled. If you change the signaling port, use it in the dashboard URL and both clients.

## Connect clients

Import `data/certs/api.crossdesk.cn_root.crt` from the app installation directory into the system trust store on both devices. The certificate generated on first start covers the public IP entered during installation. For a domain name, supply a matching certificate chain and private key.

On both devices open **Settings → General → Self-hosted service configuration**, enter the same host and signaling port, enable the configuration and save. Once both devices are online, connect using the ID and password shown on the remote device.

## Data and backups

`data/db/` contains the SQLite database. Certificates and private keys are in `data/certs/`. Find the server logs in `logs/` and the relay logs in `logs/coturn/`. Back up the app configuration and data directory before upgrading. Distribute only the root certificate to clients and keep the private keys and TURN secrets on the server.

[Deployment and certificates](https://github.com/kunkundi/crossdesk-server/blob/HEAD/docs/DEPLOYMENT_EN.md) · [Operations and upgrades](https://github.com/kunkundi/crossdesk-server/blob/HEAD/docs/OPERATIONS_EN.md)
