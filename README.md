# LocalLLM

Self-contained llama.cpp + Qwen2.5-7B-Instruct server setup for GitHub Actions:

- **`llama.cpp/`** — prebuilt llama.cpp CPU binaries for Linux x86_64 (build `b13707`, `llama-server` 1.2.0-dev), committed directly.
- **`tools/cloudflared`** + **`tools/cloudflared.yml`** — prebuilt Cloudflare Tunnel client (`2026.12.2`) and its committed Quick Tunnel config.
- **`models/`** — lightweight manifest/checksums only (no model blobs in Git).
- **GitHub Release [`model-qwen2.5-7b-instruct`](https://github.com/promikailamin/LocalLLM/releases/tag/model-qwen2.5-7b-instruct)** — hosts the Qwen2.5-7B-Instruct Q4_K_M model split into 3 assets of ≤1.9 GB, under GitHub's 2 GB release-asset limit.
- **`.github/workflows/llama.yml`** — manual workflow that downloads the model from the release, verifies SHA-256, reassembles the two GGUF files, starts `llama-server`, starts the Cloudflare Quick Tunnel, and keeps it online.

## Repository layout

| Path | Contents |
|---|---|
| `llama.cpp/` | Prebuilt llama.cpp binaries (Linux x86_64 CPU build `b13707`) |
| `tools/cloudflared` | Prebuilt `cloudflared` 2026.12.2 (linux-amd64) |
| `tools/cloudflared.yml` | Quick Tunnel config (default workflow mode; `http://127.0.0.1:11434`, QUIC) |
| `models/SHA256SUMS` | SHA-256 hashes of the 3 release parts and the 2 reconstructed GGUF files |
| `models/manifest.json` | Machine-readable model/release/part metadata |
| `models/README.md` | Release details and manual download/reassembly instructions |
| `.github/workflows/llama.yml` | Server workflow |
| `scripts/fetch-llama-binaries.sh` | Refresh committed llama.cpp binaries |

## Model storage (GitHub Release)

GitHub blocks regular Git files over 100 MiB, and storing the 4.7 GB model in Git made every checkout take several minutes. The model now lives in a release (assets allow up to 2 GB each), so `actions/checkout` only fetches the small code/binaries (~100 MB):

| Release asset | Size |
|---|---:|
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-001` | 1,900,000,000 bytes (~1.9 GB) |
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-002` | 1,900,000,000 bytes (~1.9 GB) |
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-003` | 883,073,632 bytes (~883 MB) |

The three parts concatenate to the two official split GGUF files (total 4,683,073,632 bytes), split at byte 3,993,201,344:

- `qwen2.5-7b-instruct-q4_k_m-00001-of-00002.gguf` (3,993,201,344 bytes)
- `qwen2.5-7b-instruct-q4_k_m-00002-of-00002.gguf` (689,872,288 bytes)

At runtime the workflow downloads the 3 release assets in parallel, checks each part's SHA-256 against `models/SHA256SUMS`, rebuilds both GGUF files in `$RUNNER_TEMP/models/`, verifies their SHA-256, and starts `llama-server`.

Source model: [Qwen/Qwen2.5-7B-Instruct-GGUF](https://huggingface.co/Qwen/Qwen2.5-7B-Instruct-GGUF) (Q4_K_M, Apache-2.0).

## Run the workflow

1. Open **Actions → Llama.cpp Server → Run workflow**.
2. Choose the model (`qwen2.5-7b-instruct`).
3. Set `timeout_minutes` (default `330`, max `345`; hosted runners allow at most 6 hours per job).
4. Optionally adjust `context_size` (default `4096`) and `threads` (default `0` = auto).
5. Choose `tunnel_mode` (default **`quick`** = free random `trycloudflare.com` URL, no domain needed; `named` = token-based tunnel, requires a domain in Cloudflare).

Once the run reaches **Start Cloudflare Tunnel**, the job summary contains the public URL, for example:

```
Cloudflare Quick Tunnel URL: https://random-words.trycloudflare.com
Public URL: https://random-words.trycloudflare.com
API Base:   https://random-words.trycloudflare.com/v1
```

With `tunnel_mode: quick`, the URL **changes on every run** (it is a random Cloudflare-assigned hostname, possibly with a regional subdomain like `.z1.trycloudflare.com`). It stays live until `timeout_minutes` elapse or the run is cancelled.

## API examples

List models:

```bash
curl "$URL/v1/models"
```

Chat completions (OpenAI-compatible):

```bash
curl "$URL/v1/chat/completions" \
  -H 'Content-Type: application/json' \
  -d '{
    "model": "qwen2.5-7b-instruct",
    "messages": [{"role": "user", "content": "Hello"}],
    "stream": false
  }'
```

Legacy text completion:

```bash
curl "$URL/v1/completions" \
  -H 'Content-Type: application/json' \
  -d '{"model":"qwen2.5-7b-instruct","prompt":"Hello","stream":false}'
```

Health check:

```bash
curl "$URL/health"
```

## Tunnel

The workflow supports two Cloudflare tunnel modes via the `tunnel_mode` input.

### Quick Tunnel (default — free, no domain or account needed)

- Needs no Cloudflare account, domain, or token.
- Cloudflare assigns a random `https://*.trycloudflare.com` URL on each start (possibly with a regional subdomain such as `.z1.trycloudflare.com`).
- The workflow starts it with the committed binary and config:

```bash
./tools/cloudflared tunnel --config tools/cloudflared.yml
```

- The URL is printed in the run log and job summary, and stays live until `timeout_minutes` elapse or the run is cancelled. A stable hostname is not possible with a Quick Tunnel.

### Named tunnel (optional — requires a domain in your Cloudflare account)

- Set `tunnel_mode: named`; the workflow then runs:

```bash
./tools/cloudflared tunnel --no-autoupdate run --token "$CLOUDFLARE_TUNNEL_TOKEN"
```

- The tunnel token is stored as the encrypted GitHub Actions secret **`CLOUDFLARE_TUNNEL_TOKEN`** (tunnel `4061d4b3-dbe6-4a74-82d2-f3fdf654f554`); it is never committed to Git.
- A tunnel token only connects the connector. Routing a public hostname to it requires a **Public Hostname** configured on the named tunnel in Cloudflare, and that requires a domain added to your Cloudflare account. Without a domain, use the default Quick Tunnel.
- If you do have a domain: **Zero Trust → Networks → Tunnels → tunnel `4061d4b3-dbe6-4a74-82d2-f3fdf654f554` → Public Hostname → service `HTTP` → `127.0.0.1:11434`**, then set the repository variable `TUNNEL_PUBLIC_URL` or pass `public_url` when running the workflow.

For local testing without the workflow:

```bash
./tools/cloudflared tunnel --config tools/cloudflared.yml
```

## Notes

- Checkout is now fast (~100 MB repo); the workflow downloads the 4.7 GB model from the GitHub Release on each run and verifies every part and output file with SHA-256.
- The default Quick Tunnel needs no credentials. The optional named-tunnel token is stored only as the encrypted Actions secret `CLOUDFLARE_TUNNEL_TOKEN`; rotate the token in Cloudflare and update the secret if it is ever exposed.
- The workflow uses GitHub-hosted `ubuntu-latest` runners (CPU only, no GPU). Expect a few tokens per second; generation is slow compared with GPU hosting.
- The model parts were removed from the Git repository and its history; only the manifest/checksums remain in `models/`.
