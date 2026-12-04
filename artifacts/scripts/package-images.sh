#!/usr/bin/env bash
# Pull pinned Hermes images and write docker-loadable tarballs for offline use.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LIST="${ROOT}/artifacts/images/image-list.txt"
OUT="${ROOT}/artifacts/images/tarballs"
PLATFORM="${PLATFORM:-linux/amd64}"

if ! command -v crane >/dev/null 2>&1; then
  echo "error: crane is required (https://github.com/google/go-containerregistry)" >&2
  exit 1
fi

mkdir -p "${OUT}"

while IFS= read -r line || [[ -n "${line}" ]]; do
  [[ -z "${line}" || "${line}" =~ ^# ]] && continue
  IFS='|' read -r ref _index platform_digest archive <<<"${line}"
  dest="${OUT}/${archive}"
  echo "Pulling ${ref} (${PLATFORM}) -> ${dest}"
  crane pull --platform "${PLATFORM}" --format legacy "${ref}" "${dest}"
  actual="$(crane digest --platform "${PLATFORM}" "${ref}")"
  if [[ -n "${platform_digest}" && "${actual}" != "${platform_digest}" ]]; then
    echo "warning: digest drift for ${ref}: expected ${platform_digest}, got ${actual}" >&2
  fi
  ls -lh "${dest}"
done < "${LIST}"

echo "Done. Load with: artifacts/scripts/load-images.sh"
