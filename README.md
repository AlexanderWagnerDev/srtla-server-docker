# 🎥 SRTLA Docker Server Beta

[![Docker Hub](https://img.shields.io/docker/pulls/alexanderwagnerdev/srtla-server?style=flat-square)](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
[![GitHub](https://img.shields.io/github/license/AlexanderWagnerDev/srtla-server-docker?style=flat-square)](https://github.com/AlexanderWagnerDev/srtla-server-docker)

A Docker container for running [sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla): an SRT
Live Server with integrated SRTLA link aggregation in a single binary, for low-latency streaming.

---

## 🚀 Quick Start

Start the server with `docker compose up -d`. The optional panel requires the
[/api/v1-compatible beta](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/beta); the
legacy panel (`latest`) and installer integrations using the old API are not compatible. Once the
updated beta image has been published, set `SLS_ADMIN_KEY` (or `SLS_PANEL_API_KEY` for an existing
database), `SLS_PANEL_PASSWORD` and optionally `SLS_DOMAIN_IP` in `.env`, then run
`docker compose --profile panel up -d`. For a fresh database, set `SLS_ADMIN_KEY` before starting
the server; for an existing database, use an existing valid API key.

## 📖 Usage

### Stream URLs

- **SRTLA Stream:** `srt://ip:5000?streamid={livekey}`
- **SRT Stream:** `srt://ip:4001?streamid={livekey}`
- **Watch/Playback:** `srt://ip:4000?streamid={playkey}`

### Statistics

- **Stats:** `http://ip:8789/stats?key={statskey}`
- **Health / Metrics:** `http://ip:8789/healthz`, `http://ip:8789/readyz`, `http://ip:8789/metrics`
- **API:** `http://ip:8789/api/v1`

> **Note:** `{livekey}`, `{playkey}` and `{statskey}` are managed using the `/api/v1/streams` API or
> the [compatible slspanel beta](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/beta).
> The default response is `stats.v1`. Each stream and player has a separate stats key (generated
> with `sts_…`). Player keys also work as stats keys by default
> (`api.player_key_as_stats_key = true`); disable this if viewers must not learn publisher
> credentials. Statistics always require a valid key; invalid or missing keys return HTTP 404.

### NOALBS and compatibility formats

- SRT Live Server adapter: `http://ip:8789/stats?key={statskey}&slsstats`, with publisher name
  `live`.
- OpenIRL adapter: `http://ip:8789/stats?key={statskey}&openirlstats` (no publisher field).

These are compatibility formats, not a claim of native NOALBS support. Keep stats URLs private. See
the [API documentation](https://github.com/AlexanderWagnerDev/sls-srtla/blob/v0.2.0/docs/API.md) for
all endpoints, per-player stats key rotation, per-stream takeover (`0` never, `1` same IP, `2`
always), and enforced publisher passphrases (10–79 bytes).

### Admin API key

Set `SLS_ADMIN_KEY` (at least 24 characters) to choose the admin API key that is created on the
first start. Without it, a key is generated and printed to the container log once. An imported SLS
database keeps its existing API keys. For Compose, set `SLS_ADMIN_KEY` in your environment or
`.env`; leaving it unset enables automatic key generation. The root entrypoint adds
`database.admin_key_file` to a private runtime copy of the selected TOML, including custom mounts.
Use `SLS_CONFIG` instead of `--config`/`-c` when setting `SLS_ADMIN_KEY`. If the TOML already sets
`database.admin_key_file`, use that setting instead of the environment variable. The mounted file
stays unchanged. For non-root containers, configure `database.admin_key_file` directly.

### Migrating from the SLS image

Stop the old server and back up the entire existing data directory (including `streams.key` and
`streams.hashkey` if present). Mount it at `/var/lib/sls`. On the first start the SLS `streams.db`
is backed up (`streams.db.bak-<timestamp>`) and imported once; player keys and API keys keep
working, publisher ids that are not valid tokens get a new `live_…` key. See the
[migration guide](https://github.com/AlexanderWagnerDev/sls-srtla/blob/v0.2.0/docs/MIGRATION.md).

### Configuration

The default configuration is `/etc/sls-srtla/config.toml` (see
[`conf/config.toml`](conf/config.toml)). Mount your own file there, or point `SLS_CONFIG` at it;
`SLS_ADMIN_KEY` works with a custom file too. Log level: `RUST_LOG` (default `info`). If you change
the internal HTTP listener, adjust `SLS_HEALTHCHECK_URL` (default `http://127.0.0.1:8080/readyz`)
and port mappings. Old custom TOML files must remove `api.require_stats_key` and `limits.takeover`;
unknown keys cause exit 78.

#### Keep old publisher keys and stats addresses

Old SLS/OpenIRL senders can keep publisher keys with a slash, such as `live/stream1`. Put this into
`.env` next to `docker-compose.yml` and run `docker compose up -d`:

```sh
SLS_LEGACY_PUBLISHER_ALIASES=true
```

| Variable                       | Values                                         | Meaning                                              |
| ------------------------------ | ---------------------------------------------- | ---------------------------------------------------- |
| `SLS_LEGACY_PUBLISHER_ALIASES` | `true`, `false`                                | Accept old publisher keys that are stored as aliases |
| `SLS_LEGACY_STATS_MODE`        | `disabled`, `legacy_sls_1_5`, `legacy_sls_1_0` | Serve the old `/stats/{id}` addresses                |

Both are off by default. If set, they override `[compatibility]` in the configuration file. Set them
**before** the first start with an old SLS database, so the import keeps the old keys; for a
database that is already imported, add the old keys in the panel or through the API. The old stats
addresses need no key, so keep the port firewalled and prefer `/stats?key=...`.

#### Use your own configuration file

Everything else is set in the configuration file:

1. Copy [`conf/config.toml`](conf/config.toml) next to your `docker-compose.yml` and edit it. The
   server reads it as an unprivileged user, so it must be readable (`chmod 644 config.toml`).
2. Mount it:

```yaml
volumes:
  - ./data:/var/lib/sls
  - ./config.toml:/etc/sls-srtla/config.toml:ro
```

3. Check it, then restart: `docker compose run --rm srtla-server --print-config`,
   `docker compose up -d --force-recreate srtla-server`.

With `docker run`, add `-v /path/to/config.toml:/etc/sls-srtla/config.toml:ro`. Your file replaces
the bundled one completely, so compare it with `conf/config.toml` after an update.

### Building from source

CI builds from the release tag pinned in the Dockerfile (currently `v0.1.5`) using a shallow
`git clone`, without reusing the source checkout cache. For a fresh local build:

```sh
docker build --no-cache -t sls-srtla:local .
bash tests/smoke-test.sh sls-srtla:local
```

The builder requires Rust 1.95 or newer. The exact upstream commit used by each image is recorded in
`/usr/local/share/licenses/sls-srtla/REVISION`. The workflows are independent: `Docker Validation`
runs on every branch push or manually, builds a local image and runs smoke tests without publishing.
`Docker Multi-Platform Build` is manual only and builds and publishes the eight architectures.

## 🔌 Port Configuration

| Port             | Protocol | Description     |
| ---------------- | -------- | --------------- |
| 4000             | UDP      | SRT Playback    |
| 4001             | UDP      | SRT Streaming   |
| 5000             | UDP      | SRTLA Streaming |
| 8080 (host 8789) | TCP      | Statistics/HTTP |

## 📦 Built With

This project is based on the following open-source components:

- **sls-srtla (SRT Live Server with integrated SRTLA):**
  [AlexanderWagnerDev/sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla)
- **SRT:** [Haivision/srt](https://github.com/Haivision/srt) (vendored in sls-srtla, unmodified)

## 🔗 Links

- **Docker Hub:**
  [alexanderwagnerdev/srtla-server](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
- **Installer:**
  [stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)
- **Management Panel (beta, `/api/v1`):**
  [slspanel-docker](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/beta)

## 📄 License

See LICENSE file for details. Licenses of the bundled components are in `/usr/local/share/licenses/`
inside the image.

---

## 🎥 SRTLA Docker Server Beta (Deutsch)

Ein Docker-Container für [sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla): ein SRT Live
Server mit integrierter SRTLA-Link-Aggregation in einem einzigen Binary, für Streaming mit niedriger
Latenz.

---

### 🚀 Schnellstart

Starte den Server mit `docker compose up -d`. Das optionale Panel benötigt die
[/api/v1-kompatible Beta](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/beta); das
bisherige Panel (`latest`) und Installer-Integrationen mit der alten API sind nicht kompatibel.
Sobald das aktualisierte Beta-Image veröffentlicht ist, setze `SLS_ADMIN_KEY` (oder
`SLS_PANEL_API_KEY` bei einer bestehenden Datenbank), `SLS_PANEL_PASSWORD` und optional
`SLS_DOMAIN_IP` in `.env` und starte `docker compose --profile panel up -d`. Bei einer neuen
Datenbank `SLS_ADMIN_KEY` vor dem Serverstart setzen, bei einer bestehenden Datenbank einen gültigen
vorhandenen API-Key verwenden.

### 📖 Verwendung

#### Stream-URLs

- **SRTLA Stream:** `srt://ip:5000?streamid={livekey}`
- **SRT Stream:** `srt://ip:4001?streamid={livekey}`
- **Wiedergabe:** `srt://ip:4000?streamid={playkey}`

#### Statistiken

- **Stats:** `http://ip:8789/stats?key={statskey}`
- **Health / Metriken:** `http://ip:8789/healthz`, `http://ip:8789/readyz`, `http://ip:8789/metrics`
- **API:** `http://ip:8789/api/v1`

> **Hinweis:** `{livekey}`, `{playkey}` und `{statskey}` werden über die `/api/v1/streams`-API oder
> das [kompatible slspanel-Beta](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/beta)
> verwaltet. Das Standardformat ist `stats.v1`. Jeder Stream und Player hat einen eigenen Stats-Key
> (generiert mit `sts_…`). Player-Keys funktionieren standardmäßig ebenfalls als Stats-Keys
> (`api.player_key_as_stats_key = true`); deaktiviere dies, wenn Zuschauer keine
> Publisher-Zugangsdaten erfahren sollen. Ungültige oder fehlende Keys ergeben HTTP 404.

#### NOALBS und Kompatibilitätsformate

- SRT-Live-Server-Adapter: `http://ip:8789/stats?key={statskey}&slsstats`, mit Publisher-Name
  `live`.
- OpenIRL-Adapter: `http://ip:8789/stats?key={statskey}&openirlstats` (kein Publisher-Feld).

Dies sind Kompatibilitätsformate, keine Zusage nativer NOALBS-Unterstützung. Statistik-URLs
vertraulich behandeln. Die
[API-Dokumentation](https://github.com/AlexanderWagnerDev/sls-srtla/blob/v0.2.0/docs/API.md)
beschreibt alle Endpunkte, die Rotation der Player-Stats-Keys, die Takeover-Policy pro Stream (`0`
nie, `1` gleiche IP, `2` immer) und erzwungene Publisher-Passphrasen (10–79 Byte).

#### Admin-API-Key

Mit `SLS_ADMIN_KEY` (mindestens 24 Zeichen) legst du den Admin-API-Key fest, der beim ersten Start
angelegt wird. Ohne die Variable wird ein Key erzeugt und einmalig ins Container-Log geschrieben.
Eine importierte SLS-Datenbank behält ihre bestehenden API-Keys. Setze `SLS_ADMIN_KEY` für Compose
in der Umgebung oder in `.env`; ohne Angabe wird automatisch ein Key erzeugt. Der Root-Entrypoint
ergänzt `database.admin_key_file` in einer privaten Laufzeitkopie der ausgewählten TOML, auch bei
eigenen Mounts. Wähle bei gesetztem `SLS_ADMIN_KEY` die Konfiguration über `SLS_CONFIG` statt
`--config`/`-c`. Falls `database.admin_key_file` bereits gesetzt ist, verwende diese Einstellung
statt der Umgebungsvariable. Die eingebundene Datei bleibt unverändert. Bei einem
Nicht-Root-Container muss `database.admin_key_file` direkt konfiguriert werden.

#### Migration vom SLS-Image

Den alten Server stoppen und das gesamte Datenverzeichnis sichern (einschließlich `streams.key` und
`streams.hashkey`, falls vorhanden). Das bestehende Datenverzeichnis unter `/var/lib/sls` einhängen.
Beim ersten Start wird die SLS-`streams.db` gesichert (`streams.db.bak-<timestamp>`) und einmalig
importiert; Player-Keys und API-Keys funktionieren weiter, Publisher-IDs, die keine gültigen Tokens
sind, bekommen einen neuen `live_…`-Key. Siehe
[Migrationsanleitung](https://github.com/AlexanderWagnerDev/sls-srtla/blob/v0.2.0/docs/MIGRATION.md).

#### Konfiguration

Die Standardkonfiguration ist `/etc/sls-srtla/config.toml` (siehe
[`conf/config.toml`](conf/config.toml)). Eigene Datei dort einhängen oder `SLS_CONFIG` darauf zeigen
lassen; `SLS_ADMIN_KEY` funktioniert auch mit einer eigenen Datei. Log-Level: `RUST_LOG` (Standard
`info`). Bei geändertem internem HTTP-Listener auch `SLS_HEALTHCHECK_URL` (Standard
`http://127.0.0.1:8080/readyz`) und Port-Zuordnungen anpassen. Aus älteren eigenen TOML-Dateien
müssen `api.require_stats_key` und `limits.takeover` entfernt werden; unbekannte Optionen führen zu
Exit-Code 78.

##### Alte Publisher-Keys und Statistik-Adressen behalten

Alte SLS-/OpenIRL-Sender können Publisher-Keys mit Schrägstrich wie `live/stream1` behalten. Das
hier in die `.env` neben der `docker-compose.yml` schreiben und `docker compose up -d` ausführen:

```sh
SLS_LEGACY_PUBLISHER_ALIASES=true
```

| Variable                       | Werte                                          | Bedeutung                                                    |
| ------------------------------ | ---------------------------------------------- | ------------------------------------------------------------ |
| `SLS_LEGACY_PUBLISHER_ALIASES` | `true`, `false`                                | Alte Publisher-Keys annehmen, die als Alias gespeichert sind |
| `SLS_LEGACY_STATS_MODE`        | `disabled`, `legacy_sls_1_5`, `legacy_sls_1_0` | Die alten Adressen `/stats/{id}` bereitstellen               |

Beides ist standardmäßig aus. Gesetzte Werte haben Vorrang vor `[compatibility]` in der
Konfigurationsdatei. **Vor** dem ersten Start mit einer alten SLS-Datenbank setzen, damit der Import
die alten Keys übernimmt; bei einer bereits importierten Datenbank die alten Keys im Panel oder über
die API anlegen. Die alten Statistik-Adressen brauchen keinen Key, deshalb den Port per Firewall
schützen und `/stats?key=...` bevorzugen.

##### Eigene Konfigurationsdatei verwenden

Alles andere steht in der Konfigurationsdatei:

1. [`conf/config.toml`](conf/config.toml) neben die `docker-compose.yml` kopieren und anpassen. Der
   Server liest sie ohne Root-Rechte, sie muss also lesbar sein (`chmod 644 config.toml`).
2. Einhängen:

```yaml
volumes:
  - ./data:/var/lib/sls
  - ./config.toml:/etc/sls-srtla/config.toml:ro
```

3. Prüfen und neu starten: `docker compose run --rm srtla-server --print-config`,
   `docker compose up -d --force-recreate srtla-server`.

Bei `docker run` `-v /pfad/zu/config.toml:/etc/sls-srtla/config.toml:ro` ergänzen. Die eigene Datei
ersetzt die mitgelieferte vollständig, deshalb nach einem Update mit `conf/config.toml` vergleichen.

#### Aus dem Quellcode bauen

Die CI baut per flachem `git clone` aus dem im Dockerfile festgelegten Release-Tag (aktuell
`v0.1.5`), ohne Wiederverwendung des Checkout-Caches. Für einen frischen lokalen Build:

```sh
docker build --no-cache -t sls-srtla:local .
bash tests/smoke-test.sh sls-srtla:local
```

Der Builder benötigt Rust 1.95 oder neuer. Der genaue Upstream-Commit jedes Images steht in
`/usr/local/share/licenses/sls-srtla/REVISION`. Die Workflows sind unabhängig: `Docker Validation`
läuft bei jedem Branch-Push oder manuell, baut ein lokales Image und führt Smoke-Tests ohne
Veröffentlichung aus. `Docker Multi-Platform Build` läuft ausschließlich manuell und baut und
veröffentlicht die acht Architekturen.

### 🔌 Port-Konfiguration

| Port             | Protokoll | Beschreibung     |
| ---------------- | --------- | ---------------- |
| 4000             | UDP       | SRT Wiedergabe   |
| 4001             | UDP       | SRT Streaming    |
| 5000             | UDP       | SRTLA Streaming  |
| 8080 (Host 8789) | TCP       | Statistiken/HTTP |

### 📦 Basiert auf

Dieses Projekt basiert auf folgenden Open-Source-Komponenten:

- **sls-srtla (SRT Live Server mit integriertem SRTLA):**
  [AlexanderWagnerDev/sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla)
- **SRT:** [Haivision/srt](https://github.com/Haivision/srt) (in sls-srtla enthalten, unverändert)

### 🔗 Links

- **Docker Hub:**
  [alexanderwagnerdev/srtla-server](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
- **Installer:**
  [stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)
- **Verwaltungs-Panel (Beta, `/api/v1`):**
  [slspanel-docker](https://github.com/AlexanderWagnerDev/slspanel-docker/tree/beta)

### 📄 Lizenz

Details siehe LICENSE-Datei. Die Lizenzen der enthaltenen Komponenten liegen im Image unter
`/usr/local/share/licenses/`.

## High-capacity defaults (sls-srtla v0.2.0)

The bundled config allows up to 16,384 publishers and simultaneous sessions per player key, 32,768
SRTLA groups (16,384 per source), 65,536 HTTP connections and 100,000 API and stats requests per
minute per source IP. Total and per-stream player limits remain disabled. These are configuration
ceilings, not guaranteed capacity; file descriptors, RAM, CPU and network bandwidth still constrain
deployments. Custom mounted configuration files must be updated separately. Read-only API keys and
webhook publisher keys remain masked; write/admin API keys see full keys. Webhook consumers should
identify streams by `stream_id`.
