# LocalLLM

Self-contained llama.cpp + Qwen2.5-7B/3B-Instruct (Q4_K_M) server setup for GitHub Actions:

- **`llama.cpp/`** — prebuilt llama.cpp CPU binaries for Linux x86_64 (build `b13707`, `llama-server` 1.2.0-dev), committed directly.
- **`tools/cloudflared`** + **`tools/cloudflared.yml`** — prebuilt Cloudflare Tunnel client (`2026.12.2`) and its committed Quick Tunnel config (used by `tunnel_mode: quick`).
- **`scripts/localtunnel.js`** — LocalTunnel reverse tunnel client (used by `tunnel_mode: localtunnel`).
- **21tunnel** — default tunnel mode (`tunnel_mode: 21tunnel`): the workflow downloads the `mytunnel` CLI, mints a short-lived project key for the `default` project from the `MYTUNNEL_MASTER_API_KEY` secret, and exposes the server at the stable reserved URL `https://orbit.21tunnel.com`.
- **`models/`** — lightweight manifest/checksums only (no model blobs in Git).
- **GitHub Release [`model-qwen2.5-7b-instruct`](https://github.com/promikailamin/LocalLLM/releases/tag/model-qwen2.5-7b-instruct)** — hosts the Qwen2.5-7B-Instruct Q4_K_M model split into 3 assets of ≤1.9 GB, under GitHub's 2 GB release-asset limit.
- **GitHub Release [`model-qwen2.5-3b-instruct`](https://github.com/promikailamin/LocalLLM/releases/tag/model-qwen2.5-3b-instruct)** — hosts the Qwen2.5-3B-Instruct Q4_K_M model as 2 GGUF split files (1.2 GB + 0.8 GB), under GitHub's 2 GB release-asset limit.
- **`.github/workflows/llama.yml`** — manual workflow that downloads the model from the release, verifies SHA-256, reassembles the two GGUF files, starts the selected server (`llama-server` or Ollama), starts the selected public tunnel (21tunnel by default), and keeps it online.

## Repository layout

| Path | Contents |
|---|---|
| `llama.cpp/` | Prebuilt llama.cpp binaries (Linux x86_64 CPU build `b13707`) |
| `tools/cloudflared` | Prebuilt `cloudflared` 2026.12.2 (linux-amd64) |
| `tools/cloudflared.yml` | Quick Tunnel config (`tunnel_mode: quick`; `http://127.0.0.1:11434`, QUIC) |
| `scripts/localtunnel.js` | LocalTunnel client (`tunnel_mode: localtunnel`) |
| `models/SHA256SUMS` | SHA-256 hashes of all release parts and reconstructed GGUF files (7B and 3B) |
| `models/manifest.json` | Machine-readable model/release/part metadata |
| `models/README.md` | Release details and manual download/reassembly instructions |
| `.github/workflows/llama.yml` | Server workflow |
| `scripts/fetch-llama-binaries.sh` | Refresh committed llama.cpp binaries |

## Model storage (GitHub Release)

GitHub blocks regular Git files over 100 MiB, and storing the ~7 GB of model files in Git made every checkout take several minutes. The models now live in releases (assets allow up to 2 GB each), so `actions/checkout` only fetches the small code/binaries (~100 MB).

### Qwen2.5-7B-Instruct (Q4_K_M)

| Release asset | Size |
|---|---:|
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-001` | 1,900,000,000 bytes (~1.9 GB) |
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-002` | 1,900,000,000 bytes (~1.9 GB) |
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-003` | 883,073,632 bytes (~883 MB) |

The three parts concatenate to the two official split GGUF files (total 4,683,073,632 bytes), split at byte 3,993,201,344:

- `qwen2.5-7b-instruct-q4_k_m-00001-of-00002.gguf` (3,993,201,344 bytes)
- `qwen2.5-7b-instruct-q4_k_m-00002-of-00002.gguf` (689,872,288 bytes)

### Qwen2.5-3B-Instruct (Q4_K_M)

| Release asset | Size |
|---|---:|
| `qwen2.5-3b-instruct-q4_k_m-00001-of-00002.gguf` | 1,277,299,200 bytes (~1.2 GB) |
| `qwen2.5-3b-instruct-q4_k_m-00002-of-00002.gguf` | 827,642,176 bytes (~792 MB) |

The concatenated stream is then split at byte 1,277,299,200 into the two split GGUF files (the split reproduces exactly the assets above):

- `qwen2.5-3b-instruct-q4_k_m-00001-of-00002.gguf` (1,277,299,200 bytes)
- `qwen2.5-3b-instruct-q4_k_m-00002-of-00002.gguf` (827,642,176 bytes)

At runtime the workflow downloads the release assets in parallel (of the selected model's release), checks each part's SHA-256 against `models/SHA256SUMS`, rebuilds the split GGUF files in `$RUNNER_TEMP/models/`, verifies their SHA-256, and starts the selected server (`llama-server` for `server: llama.cpp`, or `ollama serve` for `server: ollama`).

Source models: [Qwen/Qwen2.5-7B-Instruct-GGUF](https://huggingface.co/Qwen/Qwen2.5-7B-Instruct-GGUF) and [Qwen/Qwen2.5-3B-Instruct-GGUF](https://huggingface.co/Qwen/Qwen2.5-3B-Instruct-GGUF) (both Q4_K_M, Apache-2.0).

## Run the workflow

1. Open **Actions → LocalLLM Server → Run workflow**.
2. Choose the model (`qwen2.5-7b-instruct` or `qwen2.5-3b-instruct`).
3. Set `timeout_minutes` (default `330`, max `345`; hosted runners allow at most 6 hours per job).
4. Optionally adjust `context_size` (default `4096`) and `threads` (default `0` = auto).
5. Choose `tunnel_mode` (default **`21tunnel`** = stable `https://orbit.21tunnel.com` via the `MYTUNNEL_MASTER_API_KEY` secret; `localtunnel` = free random `loca.lt` URL; `quick` = free random `trycloudflare.com` URL; `named` = Cloudflare token-based tunnel, requires a domain in Cloudflare).
6. Choose `server` (default **`llama.cpp`** = run the prebuilt `llama-server`; `ollama` = install Ollama, import the downloaded GGUF via a `Modelfile` + `ollama create`, then run `ollama serve`).

Once the run reaches **Start Public Tunnel**, the job summary contains the public URL, for example:

```
21tunnel URL: https://orbit.21tunnel.com
Public URL: https://orbit.21tunnel.com
API Base:   https://orbit.21tunnel.com/v1
```

With `21tunnel`, the URL is the same reserved subdomain on every run. With `localtunnel` or `quick`, the URL **changes on every run** (a random hostname assigned by the tunnel service). It stays live until `timeout_minutes` elapse or the run is cancelled.

## Server engine

The workflow has a `server` input (default `llama.cpp`):

- **`llama.cpp`** (default) — starts the prebuilt `llama-server` with the reassembled GGUF files, using `context_size` and `threads`.
- **`ollama`** — installs Ollama (plus `zstd`), imports the reassembled GGUF(s) via a generated `Modelfile` and `ollama create <model>` (e.g. `ollama create qwen2.5-7b-instruct`), then runs `ollama serve`. Ollama exposes the same OpenAI-compatible endpoints (`/v1/models`, `/v1/chat/completions`, etc.) on `127.0.0.1:11434`. Because Ollama rejects requests whose `Host` header is not local while bound to loopback, the `ollama serve` invocations for this engine set `OLLAMA_HOST=0.0.0.0:11434`; the server is still reachable at `127.0.0.1:11434`, and tunneled requests that carry the public hostname in `Host` are accepted.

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

Health check (llama.cpp only; Ollama has no `/health`, use `/v1/models` or `/api/version`):

```bash
curl "$URL/health"
```

## Tunnel

The workflow supports four tunnel modes via the `tunnel_mode` input. All expose `http://127.0.0.1:11434` on the runner without any inbound port forwarding (GitHub-hosted runners are behind NAT with no public IP).

### 21tunnel (default — stable reserved URL)

- Uses the repository secret **`MYTUNNEL_MASTER_API_KEY`** (21tunnel master key) to mint a **short-lived, project-scoped key** for the `default` project at job start (`mytunnel projects keys mint default --ttl 12`). The master key is only passed to that mint step; the tunnel itself runs with the minted project key in a `chmod 600` file under `$RUNNER_TEMP`, which is deleted during cleanup.
- Downloads the `mytunnel` CLI (linux-x86_64) from `https://login.21tunnel.com/dl/latest`, verifies its SHA-256 against the published `SHA256SUMS`, and starts:

```bash
mytunnel http 11434 --subdomain orbit --token-file "$RUNNER_TEMP/mytunnel-project.key"
```

- The project-scoped tunnel URL is stable across runs: **`https://orbit.21tunnel.com`**.
- If the secret is missing or minting fails, the run fails during setup with the key redacted from logs.
- The master key was shared in chat when setting this up; consider rotating it in the 21tunnel dashboard and updating the secret afterward.

### LocalTunnel (free, no account or domain needed)

- Set `tunnel_mode: localtunnel`.
- The workflow installs `localtunnel@2.0.2` in `$RUNNER_TEMP` and starts **`scripts/localtunnel.js`**, which uses the official Node API:

```js
const tunnel = await localtunnel({ port: 11434, local_host: "127.0.0.1" });
console.log(`LOCALTUNNEL_URL=${tunnel.url}`);
```

- LocalTunnel assigns a random `https://*.loca.lt` URL (its current public URL format; older docs show `*.localtunnel.me`) that changes on every run.
- No tunnel binary is committed for localtunnel; it is installed from npm at job startup.
- The URL is printed in the run log and job summary and stays live until `timeout_minutes` elapse or the run is cancelled.

### Cloudflare Quick Tunnel (free, no account or domain needed)

- Set `tunnel_mode: quick`.
- Needs no Cloudflare account, domain, or token. Cloudflare assigns a random `https://*.trycloudflare.com` URL on each start (possibly with a regional subdomain such as `.z1.trycloudflare.com`).
- The workflow starts it with the committed binary and config:

```bash
./tools/cloudflared tunnel --config tools/cloudflared.yml
```

- A stable hostname is not possible with a Quick Tunnel.

### Named tunnel (optional — requires a domain in your Cloudflare account)

- Set `tunnel_mode: named`; the workflow then runs:

```bash
./tools/cloudflared tunnel --no-autoupdate run --token "$CLOUDFLARE_TUNNEL_TOKEN"
```

- The tunnel token is stored as the encrypted GitHub Actions secret **`CLOUDFLARE_TUNNEL_TOKEN`** (tunnel `4061d4b3-dbe6-4a74-82d2-f3fdf654f554`); it is never committed to Git.
- A tunnel token only connects the connector. Routing a public hostname to it requires a **Public Hostname** configured on the named tunnel in Cloudflare, and that requires a domain added to your Cloudflare account. Without a domain, use `21tunnel` or `localtunnel`/`quick`.
- If you do have a domain: **Zero Trust → Networks → Tunnels → tunnel `4061d4b3-dbe6-4a74-82d2-f3fdf654f554` → Public Hostname → service `HTTP` → `127.0.0.1:11434`**, then set the repository variable `TUNNEL_PUBLIC_URL` or pass `public_url` when running the workflow.

For local Cloudflare testing without the workflow:

```bash
./tools/cloudflared tunnel --config tools/cloudflared.yml
```

## Notes

- Checkout is now fast (~100 MB repo); the workflow downloads the 4.7 GB model from the GitHub Release on each run and verifies every part and output file with SHA-256.
- The default 21tunnel mode uses the encrypted Actions secret `MYTUNNEL_MASTER_API_KEY` only to mint a per-run 12-hour project key; no secret value is written to Git or logs. LocalTunnel and Cloudflare Quick Tunnel need no credentials. The optional named-tunnel token is stored only as the encrypted Actions secret `CLOUDFLARE_TUNNEL_TOKEN`; rotate the token in Cloudflare and update the secret if it is ever exposed.
- The workflow uses GitHub-hosted `ubuntu-latest` runners (CPU only, no GPU). Expect a few tokens per second; generation is slow compared with GPU hosting.
- The model parts were removed from the Git repository and its history; only the manifest/checksums remain in `models/`.
