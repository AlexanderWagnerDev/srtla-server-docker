# 🎥 SRTLA Docker Server Beta

[![Docker Hub](https://img.shields.io/docker/pulls/alexanderwagnerdev/srtla-server?style=flat-square)](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
[![GitHub](https://img.shields.io/github/license/AlexanderWagnerDev/srtla-server-docker?style=flat-square)](https://github.com/AlexanderWagnerDev/srtla-server-docker)

A Docker container for running [sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla): an SRT Live Server with integrated SRTLA link aggregation in a single binary, for low-latency streaming.

---

## 🚀 Quick Start

> **Recommended:** Use the automated installer for the best experience:
> 
> **[stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)**
>
> This installer provides proper configuration, management, and deployment of the SRTLA server.

## 📖 Usage

### Stream URLs

- **SRTLA Stream:** `srt://ip:5000?streamid={livekey}`
- **SRT Stream:** `srt://ip:4001?streamid={livekey}`
- **Watch/Playback:** `srt://ip:4000?streamid={playkey}`

### Statistics

- **Stats:** `http://ip:8080/stats?key={statskey}`
- **Health / Metrics:** `http://ip:8080/healthz`, `http://ip:8080/metrics`
- **API:** `http://ip:8080/api/v1` (OpenAPI: `/api/v1/openapi.json`)

> **Note:** `{livekey}`, `{playkey}` and `{statskey}` are managed with [slspanel](https://github.com/AlexanderWagnerDev/slspanel-docker) (`beta`, which uses `/api/v1`) or the `/api/v1/streams` API. The stats key is a separate per-stream key, not the player key.

### Admin API key

Set `SLS_ADMIN_KEY` (at least 24 characters) to choose the admin API key that is created on the first start. Without it, a key is generated and printed to the container log once. An imported SLS database keeps its existing API keys.

### Migrating from the SLS image

Mount the existing data directory at `/var/lib/sls`. On the first start the SLS `streams.db` is backed up (`streams.db.bak-<timestamp>`) and imported once; player keys and API keys keep working, publisher ids that are not valid tokens get a new `live_…` key. See the [migration guide](https://github.com/AlexanderWagnerDev/sls-srtla/blob/main/docs/MIGRATION.md).

### Configuration

The default configuration is `/etc/sls-srtla/config.toml` (see [`conf/config.toml`](conf/config.toml)). Mount your own file there, or point `SLS_CONFIG` at it; `SLS_ADMIN_KEY` works with a custom file too. Log level: `RUST_LOG` (default `info`).

## 🔌 Port Configuration

| Port | Protocol | Description |
|------|----------|-------------|
| 4000 | UDP | SRT Playback |
| 4001 | UDP | SRT Streaming |
| 5000 | UDP | SRTLA Streaming |
| 8080 | TCP | Statistics/HTTP |

## 📦 Built With

This project is based on the following open-source components:

- **sls-srtla (SRT Live Server with integrated SRTLA):** [AlexanderWagnerDev/sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla)
- **SRT:** [Haivision/srt](https://github.com/Haivision/srt) (vendored in sls-srtla, unmodified)

## 🔗 Links

- **Docker Hub:** [alexanderwagnerdev/srtla-server](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
- **Installer:** [stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)
- **Management Panel:** [slspanel-docker](https://github.com/AlexanderWagnerDev/slspanel-docker)

## 📄 License

See LICENSE file for details. Licenses of the bundled components are in `/usr/local/share/licenses/` inside the image.

---

# 🎥 SRTLA Docker Server Beta (Deutsch)

Ein Docker-Container für [sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla): ein SRT Live Server mit integrierter SRTLA-Link-Aggregation in einem einzigen Binary, für Streaming mit niedriger Latenz.

---

## 🚀 Schnellstart

> **Empfohlen:** Nutze den automatisierten Installer für die beste Erfahrung:
> 
> **[stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)**
>
> Dieser Installer bietet eine korrekte Konfiguration, Verwaltung und Deployment des SRTLA-Servers.

## 📖 Verwendung

### Stream-URLs

- **SRTLA Stream:** `srt://ip:5000?streamid={livekey}`
- **SRT Stream:** `srt://ip:4001?streamid={livekey}`
- **Wiedergabe:** `srt://ip:4000?streamid={playkey}`

### Statistiken

- **Stats:** `http://ip:8080/stats?key={statskey}`
- **Health / Metriken:** `http://ip:8080/healthz`, `http://ip:8080/metrics`
- **API:** `http://ip:8080/api/v1` (OpenAPI: `/api/v1/openapi.json`)

> **Hinweis:** `{livekey}`, `{playkey}` und `{statskey}` werden mit [slspanel](https://github.com/AlexanderWagnerDev/slspanel-docker) (`beta`, nutzt `/api/v1`) oder der `/api/v1/streams`-API verwaltet. Der Stats-Key ist ein eigener Key pro Stream, nicht der Player-Key.

### Admin-API-Key

Mit `SLS_ADMIN_KEY` (mindestens 24 Zeichen) legst du den Admin-API-Key fest, der beim ersten Start angelegt wird. Ohne die Variable wird ein Key erzeugt und einmalig ins Container-Log geschrieben. Eine importierte SLS-Datenbank behält ihre bestehenden API-Keys.

### Migration vom SLS-Image

Das bestehende Datenverzeichnis unter `/var/lib/sls` einhängen. Beim ersten Start wird die SLS-`streams.db` gesichert (`streams.db.bak-<timestamp>`) und einmalig importiert; Player-Keys und API-Keys funktionieren weiter, Publisher-IDs, die keine gültigen Tokens sind, bekommen einen neuen `live_…`-Key. Siehe [Migrationsanleitung](https://github.com/AlexanderWagnerDev/sls-srtla/blob/main/docs/MIGRATION.md).

### Konfiguration

Die Standardkonfiguration ist `/etc/sls-srtla/config.toml` (siehe [`conf/config.toml`](conf/config.toml)). Eigene Datei dort einhängen oder `SLS_CONFIG` darauf zeigen lassen; `SLS_ADMIN_KEY` funktioniert auch mit einer eigenen Datei. Log-Level: `RUST_LOG` (Standard `info`).

## 🔌 Port-Konfiguration

| Port | Protokoll | Beschreibung |
|------|-----------|--------------|
| 4000 | UDP | SRT Wiedergabe |
| 4001 | UDP | SRT Streaming |
| 5000 | UDP | SRTLA Streaming |
| 8080 | TCP | Statistiken/HTTP |

## 📦 Basiert auf

Dieses Projekt basiert auf folgenden Open-Source-Komponenten:

- **sls-srtla (SRT Live Server mit integriertem SRTLA):** [AlexanderWagnerDev/sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla)
- **SRT:** [Haivision/srt](https://github.com/Haivision/srt) (in sls-srtla enthalten, unverändert)

## 🔗 Links

- **Docker Hub:** [alexanderwagnerdev/srtla-server](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
- **Installer:** [stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)
- **Verwaltungs-Panel:** [slspanel-docker](https://github.com/AlexanderWagnerDev/slspanel-docker)

## 📄 Lizenz

Details siehe LICENSE-Datei. Die Lizenzen der enthaltenen Komponenten liegen im Image unter `/usr/local/share/licenses/`.
