# tools

Prebuilt command-line tools committed to the repository so the workflow does not download them on every run.

## `cloudflared`

- Version: `cloudflared version 2026.12.2 (built 2026-12-17-17:19 UTC)`
- Platform: Linux x86_64 (`cloudflared-linux-amd64`)
- Source: <https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64>
- License: Apache-2.0 (Cloudflare)
- Config: `tools/cloudflared.yml` is an optional local Quick Tunnel config. The workflow uses the repository secret `CLOUDFLARE_TUNNEL_TOKEN` (named tunnel `4061d4b3-dbe6-4a74-82d2-f3fdf654f554`).

Used by `.github/workflows/llama.yml` with the named tunnel token:

```bash
./tools/cloudflared tunnel --no-autoupdate run --token "$CLOUDFLARE_TUNNEL_TOKEN"
```

The token is stored only as the GitHub Actions secret `CLOUDFLARE_TUNNEL_TOKEN` and is never committed to the repository.

For local Quick Tunnels without an account/token (ephemeral random URL), still available:

```bash
./tools/cloudflared tunnel --config tools/cloudflared.yml
```

The public hostname for the named tunnel is configured in the Cloudflare dashboard (Networks → Tunnels → tunnel `4061d4b3-dbe6-4a74-82d2-f3fdf654f554` → Public Hostname → service `HTTP` → `127.0.0.1:11434`). Set the workflow input `public_url` or repository variable `TUNNEL_PUBLIC_URL` (e.g. `https://llm.example.com`) so the workflow can verify the public API and print the URL.

To refresh it:

```bash
curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 \
  -o tools/cloudflared
chmod +x tools/cloudflared
./tools/cloudflared --version
```
