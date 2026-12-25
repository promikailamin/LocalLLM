# models

The model weights are **not stored in Git** (that made every checkout download ~4.5 GiB). Instead they are published as assets on this repository's GitHub Release:

- Release: [`model-qwen2.5-7b-instruct`](https://github.com/promikailamin/LocalLLM/releases/tag/model-qwen2.5-7b-instruct)
- Model: **Qwen2.5-7B-Instruct** (GGUF, Q4_K_M)
- Source: <https://huggingface.co/Qwen/Qwen2.5-7B-Instruct-GGUF>
- License: Apache-2.0 (Qwen2.5-7B-Instruct)
- Total size: 4,683,073,632 bytes

## Release assets

The concatenation of the two official split GGUF files is split into three parts below GitHub's 2 GiB per-asset release limit (1.9 GB each, last part is the remainder):

| Asset | Size (bytes) | SHA-256 |
|---|---:|---|
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-001` | 1,900,000,000 | `671553b935501332e8fafbacfd4f39c0c0e206452a1acb9120a80e0a6ff24316` |
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-002` | 1,900,000,000 | `bf0384479ab15c17b0a6ecfbc27e897ddf1e3d986d14fddedc2846a05ecf436b` |
| `qwen2.5-7b-instruct-q4_k_m.gguf.part-003` | 883,073,632 | `0223ac6947db9ce42860e04d998cd60937d3a6895f3d64147adf120077692885` |

The stream is then split at byte 3,993,201,344 into the two original GGUF files:

| Original GGUF file | Size (bytes) | SHA-256 |
|---|---:|---|
| `qwen2.5-7b-instruct-q4_k_m-00001-of-00002.gguf` | 3,993,201,344 | `dfce12e3862a5283ccfb88221b48480e58745165de856439950d0f22590580db` |
| `qwen2.5-7b-instruct-q4_k_m-00002-of-00002.gguf` | 689,872,288 | `539cf93f78e887edea1c04e2d7d8cdaca9d01dae9c9025bcb8accbe29df3d72a` |

`SHA256SUMS` lists all of these hashes; `manifest.json` has the same information in JSON.

## Manual download and reassembly

```bash
TAG=model-qwen2.5-7b-instruct
BASE="https://github.com/promikailamin/LocalLLM/releases/download/${TAG}"
mkdir -p /tmp/qwen-model && cd /tmp/qwen-model

for p in \
  qwen2.5-7b-instruct-q4_k_m.gguf.part-001 \
  qwen2.5-7b-instruct-q4_k_m.gguf.part-002 \
  qwen2.5-7b-instruct-q4_k_m.gguf.part-003; do
  curl -fL --retry 5 -O "${BASE}/${p}"
done

sha256sum -c <(grep '\.part-' /path/to/LocalLLM/models/SHA256SUMS)

cat qwen2.5-7b-instruct-q4_k_m.gguf.part-* > combined.bin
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
