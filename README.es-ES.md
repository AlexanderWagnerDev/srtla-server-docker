# 🎥 SRTLA Docker Server

[![Docker Hub](https://img.shields.io/docker/pulls/alexanderwagnerdev/srtla-server?style=flat-square)](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
[![GitHub](https://img.shields.io/github/license/AlexanderWagnerDev/srtla-server-docker?style=flat-square)](https://github.com/AlexanderWagnerDev/srtla-server-docker)

Un contenedor Docker para ejecutar un servidor SRTLA con
[sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla), con SRTLA integrado para transmisión
con baja latencia.

---

## 🚀 Inicio Rápido

> **Recomendado:** Utiliza el instalador automatizado para obtener la mejor experiencia:
>
> **[stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)**
>
> Este instalador proporciona la configuración, gestión y despliegue adecuados del servidor SRTLA.

## 📖 Uso

### URLs de transmisión

- **Transmisión SRTLA:** `srt://ip:5000?streamid={livekey}`
- **Transmisión SRT:** `srt://ip:4001?streamid={livekey}`
- **Visualización/Reproducción:** `srt://ip:4000?streamid={playkey}`

### Estadísticas

- **Estadísticas modernas:** `http://ip:8789/stats?key={statskey}`
- **Estadísticas compatibles con SLS:** `http://ip:8789/stats?key={statskey}&slsstats` (NOALBS:
  publicador `live`)

> **Nota:** `{livekey}`, `{playkey}` y `{statskey}` se administran mediante `/api/v1/streams` o un
> [slspanel](https://github.com/AlexanderWagnerDev/slspanel-docker) compatible. Las estadísticas
> requieren una clave válida; las claves de reproducción también funcionan por defecto. El formato
> predeterminado es `stats.v1`.

### Migración y compilación

Detén el servidor anterior y respalda todo el directorio de datos antes de iniciar la nueva imagen.
La base de datos de SLS se importa una sola vez. Consulta la
[guía de migración](https://github.com/AlexanderWagnerDev/sls-srtla/blob/v0.2.0/docs/MIGRATION.md).
La configuración es `conf/config.toml`; para usar una propia, móntala con
`./config.toml:/etc/sls-srtla/config.toml:ro`. Para conservar las claves de publicación antiguas con
barra (`live/stream1`), define `SLS_LEGACY_PUBLISHER_ALIASES=true` en `.env` antes del primer
inicio. El Dockerfile clona la etiqueta de publicación fijada (`v0.1.5`); la compilación requiere
Rust 1.95 o superior. Las validaciones y la publicación de imágenes son flujos de trabajo
independientes.

## 🔌 Configuración de puertos

| Puerto           | Protocolo | Descripción       |
| ---------------- | --------- | ----------------- |
| 4000             | UDP       | Reproducción SRT  |
| 4001             | UDP       | Transmisión SRT   |
| 5000             | UDP       | Transmisión SRTLA |
| 8080 (host 8789) | TCP       | Estadísticas/HTTP |

## 📦 Desarrollado con

Este proyecto se basa en los siguientes componentes de código abierto:

- **sls-srtla (SRT con SRTLA integrado):**
  [AlexanderWagnerDev/sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla)
- **SRT:** [Haivision/srt](https://github.com/Haivision/srt) (incluido sin modificaciones en
  sls-srtla)

## 🔗 Enlaces

- **Docker Hub:**
  [alexanderwagnerdev/srtla-server](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
- **Instalador:**
  [stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)
- **Panel de administración:**
  [slspanel-docker](https://github.com/AlexanderWagnerDev/slspanel-docker)

## 📄 Licencia

Consulta el archivo LICENSE para más detalles.

---

## 🎥 SRTLA Docker Server (Español)

Un contenedor Docker para ejecutar un servidor SRTLA con
[sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla), con SRTLA integrado para transmisión
con baja latencia.

---

### 🚀 Inicio Rápido

> **Recomendado:** Utiliza el instalador automatizado para obtener la mejor experiencia:
>
> **[stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)**
>
> Este instalador proporciona la configuración, gestión y despliegue adecuados del servidor SRTLA.

### 📖 Uso

#### URLs de transmisión

- **Transmisión SRTLA:** `srt://ip:5000?streamid={livekey}`
- **Transmisión SRT:** `srt://ip:4001?streamid={livekey}`
- **Reproducción:** `srt://ip:4000?streamid={playkey}`

#### Estadísticas

- **Estadísticas modernas:** `http://ip:8789/stats?key={statskey}`
- **Estadísticas compatibles con SLS:** `http://ip:8789/stats?key={statskey}&slsstats` (NOALBS:
  publicador `live`)

> **Nota:** `{livekey}`, `{playkey}` y `{statskey}` se administran mediante `/api/v1/streams` o un
> [slspanel](https://github.com/AlexanderWagnerDev/slspanel-docker) compatible. Las estadísticas
> requieren una clave válida; las claves de reproducción también funcionan por defecto. El formato
> predeterminado es `stats.v1`.

#### Migración y compilación

Detén el servidor anterior y respalda todo el directorio de datos antes de iniciar la nueva imagen.
La base de datos de SLS se importa una sola vez. Consulta la
[guía de migración](https://github.com/AlexanderWagnerDev/sls-srtla/blob/v0.2.0/docs/MIGRATION.md).
La configuración es `conf/config.toml`; para usar una propia, móntala con
`./config.toml:/etc/sls-srtla/config.toml:ro`. Para conservar las claves de publicación antiguas con
barra (`live/stream1`), define `SLS_LEGACY_PUBLISHER_ALIASES=true` en `.env` antes del primer
inicio. El Dockerfile clona la etiqueta de publicación fijada (`v0.1.5`); la compilación requiere
Rust 1.95 o superior. Las validaciones y la publicación de imágenes son flujos de trabajo
independientes.

### 🔌 Configuración de puertos

| Puerto           | Protocolo | Descripción       |
| ---------------- | --------- | ----------------- |
| 4000             | UDP       | Reproducción SRT  |
| 4001             | UDP       | Transmisión SRT   |
| 5000             | UDP       | Transmisión SRTLA |
| 8080 (host 8789) | TCP       | Estadísticas/HTTP |

### 📦 Tecnologías utilizadas

Este proyecto se basa en los siguientes componentes de código abierto:

- **sls-srtla (SRT con SRTLA integrado):**
  [AlexanderWagnerDev/sls-srtla](https://github.com/AlexanderWagnerDev/sls-srtla)
- **SRT:** [Haivision/srt](https://github.com/Haivision/srt) (incluido sin modificaciones en
  sls-srtla)

### 🔗 Enlaces

- **Docker Hub:**
  [alexanderwagnerdev/srtla-server](https://hub.docker.com/r/alexanderwagnerdev/srtla-server)
- **Instalador:**
  [stream-relay-installer](https://github.com/AlexanderWagnerDev/stream-relay-installer)
- **Panel de administración:**
  [slspanel-docker](https://github.com/AlexanderWagnerDev/slspanel-docker)

### 📄 Licencia

Consulta el archivo LICENSE para más detalles.
