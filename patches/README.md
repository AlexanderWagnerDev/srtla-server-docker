# Upstream compatibility

This image builds unmodified [OpenIRL/srt v1.5.7+openirl.0](https://github.com/OpenIRL/srt/tree/v1.5.7%2Bopenirl.0) and applies the checked-in patch to [SLS 1.5.2](https://github.com/OpenIRL/srt-live-server/tree/1.5.2). The patch adapts the socket option and SRTLA statistics v2 while preserving existing HTTP field names and units. The Docker build checks that it applies cleanly before compiling.

SLS was declared unmaintained on December 5, 2026. This is a transitional compatibility fix, not a migration to OpenIRL Relay. Test plain SRT, bonded SRTLA, encryption, reconnects and both stats formats before deployment.

Upstream licenses are included under `/usr/local/share/licenses/`. See [OpenIRL licensing notes](https://github.com/OpenIRL/srt/blob/v1.5.7%2Bopenirl.0/LICENSING.md). Distributors must make corresponding source, including applicable patches and build scripts, available as required by the licenses.
