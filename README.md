# 🎥 SRTLA Docker Server

[![Docker Hub](https://img.shields.io/docker/pulls/alexanderwagnerdev/srtla-server?style=flat-square)](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
[![GitHub](https://img.shields.io/github/license/AlexanderWagnerDev/srtla-server-docker?style=flat-square)](https://github.com/AlexanderWagnerDev/srtla-server-docker)

A Docker container for running [sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla): an SRT Live Server with integrated SRTLA link aggregation in a single binary, for low-latency streaming.

---

## 🚀 Quick Start

Start the server with `docker compose up -d`. The optional panel uses `alexanderwagnerdev/slspanel:own`. Wait for the `/api/v1`-compatible `own` image to be published before enabling the panel. Until then, manage streams directly through the API. Installer integrations using the old API are not compatible. Once the updated image is available, set `SLS_ADMIN_KEY` (or `SLS_PANEL_API_KEY` for an existing database), `SLS_PANEL_PASSWORD` and optionally `SLS_DOMAIN_IP` in `.env`, then run `docker compose --profile panel up -d`. For a fresh database, set `SLS_ADMIN_KEY` before starting the server; for an existing database, use an existing valid API key.

## 📖 Usage

### Stream URLs

- **SRTLA Stream:** `srt://ip:5000?streamid={livekey}`
- **SRT Stream:** `srt://ip:4001?streamid={livekey}`
- **Watch/Playback:** `srt://ip:4000?streamid={playkey}`

### Statistics

- **Stats:** `http://ip:8080/stats?key={statskey}`
- **Health / Metrics:** `http://ip:8080/healthz`, `http://ip:8080/metrics`
- **API:** `http://ip:8080/api/v1` (OpenAPI: `/api/v1/openapi.json`)

> **Note:** `{livekey}`, `{playkey}` and `{statskey}` are managed using the `/api/v1/streams` API or the [slspanel `own` image](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/own) once its API-compatible update is published. The stats key is a separate per-stream key, not the player key.

### Admin API key

Set `SLS_ADMIN_KEY` (at least 24 characters) to choose the admin API key that is created on the first start. Without it, a key is generated and printed to the container log once. An imported SLS database keeps its existing API keys. For Compose, set `SLS_ADMIN_KEY` in your environment or `.env`; leaving it unset enables automatic key generation. The root entrypoint adds `database.admin_key_file` to a private runtime copy of the selected TOML, including custom mounts. Use `SLS_CONFIG` instead of `--config`/`-c` when setting `SLS_ADMIN_KEY`. If the TOML already sets `database.admin_key_file`, use that setting instead of the environment variable. The mounted file stays unchanged. For non-root containers, configure `database.admin_key_file` directly.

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
- **Management Panel (own, API-compatible image required):** [slspanel-docker](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/own)

## 📄 License

See LICENSE file for details. Licenses of the bundled components are in `/usr/local/share/licenses/` inside the image.

---

# 🎥 SRTLA Docker Server (Deutsch)

Ein Docker-Container für [sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla): ein SRT Live Server mit integrierter SRTLA-Link-Aggregation in einem einzigen Binary, für Streaming mit niedriger Latenz.

---

## 🚀 Schnellstart

Starte den Server mit `docker compose up -d`. Das optionale Panel verwendet `alexanderwagnerdev/slspanel:own`. Aktiviere das Panel erst, sobald das mit `/api/v1` kompatible `own`-Image veröffentlicht wurde. Bis dahin werden Streams direkt über die API verwaltet. Installer-Integrationen mit der alten API sind nicht kompatibel. Sobald das aktualisierte Image verfügbar ist, setze `SLS_ADMIN_KEY` (oder `SLS_PANEL_API_KEY` bei einer bestehenden Datenbank), `SLS_PANEL_PASSWORD` und optional `SLS_DOMAIN_IP` in `.env` und starte `docker compose --profile panel up -d`. Bei einer neuen Datenbank `SLS_ADMIN_KEY` vor dem Serverstart setzen, bei einer bestehenden Datenbank einen gültigen vorhandenen API-Key verwenden.

## 📖 Verwendung

### Stream-URLs

- **SRTLA Stream:** `srt://ip:5000?streamid={livekey}`
- **SRT Stream:** `srt://ip:4001?streamid={livekey}`
- **Wiedergabe:** `srt://ip:4000?streamid={playkey}`

### Statistiken

- **Stats:** `http://ip:8080/stats?key={statskey}`
- **Health / Metriken:** `http://ip:8080/healthz`, `http://ip:8080/metrics`
- **API:** `http://ip:8080/api/v1` (OpenAPI: `/api/v1/openapi.json`)

> **Hinweis:** `{livekey}`, `{playkey}` und `{statskey}` werden über die `/api/v1/streams`-API oder das [slspanel-`own`-Image](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/own) nach Veröffentlichung des API-kompatiblen Updates verwaltet. Der Stats-Key ist ein eigener Key pro Stream, nicht der Player-Key.

### Admin-API-Key

Mit `SLS_ADMIN_KEY` (mindestens 24 Zeichen) legst du den Admin-API-Key fest, der beim ersten Start angelegt wird. Ohne die Variable wird ein Key erzeugt und einmalig ins Container-Log geschrieben. Eine importierte SLS-Datenbank behält ihre bestehenden API-Keys. Setze `SLS_ADMIN_KEY` für Compose in der Umgebung oder in `.env`; ohne Angabe wird automatisch ein Key erzeugt. Der Root-Entrypoint ergänzt `database.admin_key_file` in einer privaten Laufzeitkopie der ausgewählten TOML, auch bei eigenen Mounts. Wähle bei gesetztem `SLS_ADMIN_KEY` die Konfiguration über `SLS_CONFIG` statt `--config`/`-c`. Falls `database.admin_key_file` bereits gesetzt ist, verwende diese Einstellung statt der Umgebungsvariable. Die eingebundene Datei bleibt unverändert. Bei einem Nicht-Root-Container muss `database.admin_key_file` direkt konfiguriert werden.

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
- **Verwaltungs-Panel (own, API-kompatibles Image erforderlich):** [slspanel-docker](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/own)

## 📄 Lizenz

Details siehe LICENSE-Datei. Die Lizenzen der enthaltenen Komponenten liegen im Image unter `/usr/local/share/licenses/`.
