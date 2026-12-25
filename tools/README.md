# tools

Prebuilt command-line tools committed to the repository so the workflow does not download them on every run.

## `cloudflared`

- Version: `cloudflared version 2026.12.2 (built 2026-12-17-17:19 UTC)`
- Platform: Linux x86_64 (`cloudflared-linux-amd64`)
- Source: <https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64>
- License: Apache-2.0 (Cloudflare)
- Config: `tools/cloudflared.yml` (points at `http://127.0.0.1:11434`, no autoupdate, QUIC)

Used by `.github/workflows/llama.yml` to open a Cloudflare Quick Tunnel to `http://127.0.0.1:11434`:

```bash
./tools/cloudflared tunnel --config tools/cloudflared.yml
```

Quick Tunnels need no account, token, or credentials, and do not write any persistent config files. The public `*.trycloudflare.com` URL is random on every start (Cloudflare may add a regional subdomain such as `.z1.trycloudflare.com`), so the workflow reads the URL from the cloudflared log each run.

Note: a fixed hostname requires a Cloudflare **named tunnel** (`cloudflared tunnel login`, a domain on Cloudflare, and `~/.cloudflared/<tunnel-id>.json` credentials). Those credentials are secrets and are intentionally not committed to this public repository.

To refresh it:

```bash
curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 \
  -o tools/cloudflared
chmod +x tools/cloudflared
./tools/cloudflared --version
```
