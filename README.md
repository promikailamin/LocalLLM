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
| `tools/cloudflared.yml` | Quick Tunnel config (`http://127.0.0.1:11434`, QUIC, no autoupdate) |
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

Once the run reaches **Start Cloudflare Quick Tunnel**, the job summary contains the public URL, for example:

```
Public URL: https://random-words.trycloudflare.com
API Base:   https://random-words.trycloudflare.com/v1
```

The URL stays live until `timeout_minutes` elapse or the run is cancelled.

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

The Cloudflare Quick Tunnel is started with the committed binary and config:

```bash
./tools/cloudflared tunnel --config tools/cloudflared.yml
```

No account, token, or per-run setup is required. Quick Tunnels are ephemeral, so each start gets a new random `https://*.trycloudflare.com` URL (possibly with a regional subdomain like `.z1.trycloudflare.com`); the workflow extracts that URL from the cloudflared log. A fixed hostname would require a named Cloudflare tunnel and secret credentials, which are not stored in this public repo.

## Notes

- Checkout is now fast (~100 MB repo); the workflow downloads the 4.7 GB model from the GitHub Release on each run and verifies every part and output file with SHA-256.
- The workflow uses GitHub-hosted `ubuntu-latest` runners (CPU only, no GPU). Expect a few tokens per second; generation is slow compared with GPU hosting.
- The model parts were removed from the Git repository and its history; only the manifest/checksums remain in `models/`.
