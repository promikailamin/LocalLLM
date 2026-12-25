# tools

Prebuilt command-line tools committed to the repository so the workflow does not download them on every run.

## `cloudflared`

- Version: `cloudflared version 2026.12.2 (built 2026-12-17-17:19 UTC)`
- Platform: Linux x86_64 (`cloudflared-linux-amd64`)
- Source: <https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64>
- License: Apache-2.0 (Cloudflare)
- Config: `tools/cloudflared.yml` is the Quick Tunnel config used by the workflow in `tunnel_mode: quick` (no domain or account needed; random `https://*.trycloudflare.com` URL per run). The default workflow mode is `21tunnel` (stable `https://orbit-localllm.21tunnel.com` via the `MYTUNNEL_MASTER_API_KEY` secret); `tunnel_mode: localtunnel` (`scripts/localtunnel.js`) and `tunnel_mode: quick` do not require a domain. The optional `tunnel_mode: named` uses the repository secret `CLOUDFLARE_TUNNEL_TOKEN` (tunnel `4061d4b3-dbe6-4a74-82d2-f3fdf654f554`), which requires a domain in Cloudflare for a public hostname route.

Used by `.github/workflows/llama.yml` in Quick Tunnel mode (`tunnel_mode: quick`):

```bash
./tools/cloudflared tunnel --config tools/cloudflared.yml
```

Optional named-tunnel mode:

```bash
./tools/cloudflared tunnel --no-autoupdate run --token "$CLOUDFLARE_TUNNEL_TOKEN"
```

The named-tunnel token is stored only as the GitHub Actions secret `CLOUDFLARE_TUNNEL_TOKEN` and is never committed to the repository. A connector token cannot create Public Hostname routes or DNS records by itself; configure a **Public Hostname** on tunnel `4061d4b3-dbe6-4a74-82d2-f3fdf654f554` (service `HTTP` → `127.0.0.1:11434`) in the Cloudflare dashboard, then set the workflow input `public_url` or repository variable `TUNNEL_PUBLIC_URL` (e.g. `https://llm.example.com`) so the workflow can verify the public API and print the URL. If no domain is available, use the default 21tunnel mode, LocalTunnel mode, or Cloudflare Quick Tunnel mode.

To refresh it:

```bash
curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 \
  -o tools/cloudflared
chmod +x tools/cloudflared
./tools/cloudflared --version
```
