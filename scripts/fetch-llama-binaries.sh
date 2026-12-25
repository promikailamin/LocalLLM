#!/usr/bin/env bash
set -euo pipefail

# Refresh the prebuilt llama.cpp binaries committed to this repository.
#
# Usage:
#   scripts/fetch-llama-binaries.sh [build-tag] [asset-name]
#
# Examples:
#   scripts/fetch-llama-binaries.sh
#   scripts/fetch-llama-binaries.sh b13707 llama-b13707-bin-ubuntu-x64.tar.gz

BUILD="${1:-b13707}"
ASSET="${2:-llama-${BUILD}-bin-ubuntu-x64.tar.gz}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
URL="https://github.com/ggml-org/llama.cpp/releases/download/${BUILD}/${ASSET}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "Downloading ${URL}"
curl -fL --retry 5 --retry-delay 5 -o "${TMP}/${ASSET}" "${URL}"

mkdir -p "${TMP}/extract"
tar -xzf "${TMP}/${ASSET}" -C "${TMP}/extract"
SRC="$(find "${TMP}/extract" -mindepth 1 -maxdepth 1 -type d | head -n 1)"

if [ -z "${SRC}" ] || [ ! -x "${SRC}/llama-server" ]; then
  echo "llama-server was not found in the downloaded archive" >&2
  exit 1
fi

VERSION="$("${SRC}/llama-server" --version 2>&1 | head -n 1 || true)"

rm -rf "${ROOT}/llama.cpp"
cp -a "${SRC}" "${ROOT}/llama.cpp"

cat > "${ROOT}/llama.cpp/BUILD_INFO.txt" <<EOF
Prebuilt llama.cpp binaries
===========================

Build:      ${BUILD}
Version:    ${VERSION}
Target:     Linux x86_64 (CPU, Ubuntu build)
Source:     https://github.com/ggml-org/llama.cpp/releases/tag/${BUILD}
Asset:      ${ASSET}
License:    MIT (see LICENSE in this directory)

Main entry point used by .github/workflows/llama.yml:
  ./llama.cpp/llama-server
EOF

echo "Updated ${ROOT}/llama.cpp to build ${BUILD}"
echo "Commit the changes with: git add llama.cpp && git commit -m 'Update llama.cpp binaries to ${BUILD}'"
