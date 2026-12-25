# models

The model weights are **not stored in Git** (that made every checkout download ~7 GB). Instead they are published as assets on this repository's GitHub Releases:

- Release: [`model-qwen2.5-7b-instruct`](https://github.com/promikailamin/LocalLLM/releases/tag/model-qwen2.5-7b-instruct)
- Release: [`model-qwen2.5-3b-instruct`](https://github.com/promikailamin/LocalLLM/releases/tag/model-qwen2.5-3b-instruct)
- Models: **Qwen2.5-7B-Instruct** and **Qwen2.5-3B-Instruct** (GGUF, Q4_K_M)
- Sources: <https://huggingface.co/Qwen/Qwen2.5-7B-Instruct-GGUF> and <https://huggingface.co/Qwen/Qwen2.5-3B-Instruct-GGUF>
- License: Apache-2.0 (Qwen2.5-7B-Instruct, Qwen2.5-3B-Instruct)
- Total size: 4,683,073,632 bytes (7B) + 2,104,941,376 bytes (3B, sum of the two split GGUF files)

`SHA256SUMS` lists all release asset / reconstructed GGUF file hashes; `manifest.json` has the same information in JSON.

## Release assets

Each model's release assets are listed below (all under GitHub's 2 GiB per-asset limit).

### qwen2.5-7b-instruct

| Asset | Size (bytes) | SHA-256 |
|---|---:|---|
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-001` | 1900000000 | `671553b935501332e8fafbacfd4f39c0c0e206452a1acb9120a80e0a6ff24316` |
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-002` | 1900000000 | `bf0384479ab15c17b0a6ecfbc27e897ddf1e3d986d14fddedc2846a05ecf436b` |
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-003` | 883073632 | `0223ac6947db9ce42860e04d998cd60937d3a6895f3d64147adf120077692885` |

The concatenated stream is then split at byte 3993201344 into the two split GGUF files:

| Original GGUF file | Size (bytes) | SHA-256 |
|---|---:|---|
| `qwen2.5-7b-instruct-q4_k_m-00001-of-00002.gguf` | 3993201344 | `dfce12e3862a5283ccfb88221b48480e58745165de856439950d0f22590580db` |
| `qwen2.5-7b-instruct-q4_k_m-00002-of-00002.gguf` | 689872288 | `539cf93f78e887edea1c04e2d7d8cdaca9d01dae9c9025bcb8accbe29df3d72a` |

### qwen2.5-3b-instruct

| Asset | Size (bytes) | SHA-256 |
|---|---:|---|
| `qwen2.5-3b-instruct-q4_k_m-00001-of-00002.gguf` | 1277299200 | `503a540a0e51ad5688b5e3dc988879ae09e6e871155cf7ef9741747d3430d611` |
| `qwen2.5-3b-instruct-q4_k_m-00002-of-00002.gguf` | 827642176 | `e26fb85db43e493a5d704da01663ac3cb544ed5eaf36974347f9136df72c58d1` |

The concatenated stream is then split at byte 1277299200 into the two split GGUF files:

| Original GGUF file | Size (bytes) | SHA-256 |
|---|---:|---|
| `qwen2.5-3b-instruct-q4_k_m-00001-of-00002.gguf` | 1277299200 | `503a540a0e51ad5688b5e3dc988879ae09e6e871155cf7ef9741747d3430d611` |
| `qwen2.5-3b-instruct-q4_k_m-00002-of-00002.gguf` | 827642176 | `e26fb85db43e493a5d704da01663ac3cb544ed5eaf36974347f9136df72c58d1` |

## Manual download and reassembly

```bash
TAG=model-qwen2.5-7b-instruct
BASE="https://github.com/promikailamin/LocalLLM/releases/download/${TAG}"
mkdir -p /tmp/qwen-model && cd /tmp/qwen-model

for p in \
  qwen2.5-7b-instruct-q4_k_m.gguf.part-001 \
  qwen2.5-7b-instruct-q4_k_m.gguf.part-002 \
  qwen2.5-7b-instruct-q4_k_m.gguf.part-003 \
do
  curl -fL --retry 5 -O "${BASE}/${p}"
done

sha256sum -c <(grep '\.part-' /path/to/LocalLLM/models/SHA256SUMS)

cat qwen2.5-7b-instruct-q4_k_m.gguf.part-001 qwen2.5-7b-instruct-q4_k_m.gguf.part-002 qwen2.5-7b-instruct-q4_k_m.gguf.part-003 > combined.bin
head -c 3993201344 combined.bin > qwen2.5-7b-instruct-q4_k_m-00001-of-00002.gguf
tail -c +3993201345 combined.bin > qwen2.5-7b-instruct-q4_k_m-00002-of-00002.gguf
rm combined.bin

sha256sum -c <(grep -v '\.part-' /path/to/LocalLLM/models/SHA256SUMS)
```

Then pass the first split to llama.cpp:

```bash
../llama.cpp/llama-server -m qwen2.5-7b-instruct-q4_k_m-00001-of-00002.gguf --alias qwen2.5-7b-instruct
```

`.github/workflows/llama.yml` performs exactly these steps (download parts from the release, verify part SHA-256, rebuild both GGUF files, verify their SHA-256) on every run.
