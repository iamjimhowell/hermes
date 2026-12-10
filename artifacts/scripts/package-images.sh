#!/usr/bin/env bash
# Pull pinned Hermes images into artifacts/images/ as docker-loadable .tar archives.
# Writes LOCAL files only — do not commit the real archives (placeholders stay in git).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LIST="${ROOT}/artifacts/images/image-list.txt"
OUT="${ROOT}/artifacts/images"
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

  case "${archive}" in
    *.tar)
      crane pull --platform "${PLATFORM}" --format legacy "${ref}" "${dest}"
      ;;
    *)
      echo "error: unsupported archive suffix in ${archive} (expected .tar)" >&2
      exit 1
      ;;
  esac

  actual="$(crane digest --platform "${PLATFORM}" "${ref}")"
  if [[ -n "${platform_digest}" && "${actual}" != "${platform_digest}" ]]; then
    echo "warning: digest drift for ${ref}: expected ${platform_digest}, got ${actual}" >&2
  fi
  ls -lh "${dest}"
done < "${LIST}"

(
  cd "${OUT}"
  # shellcheck disable=SC2046
  sha256sum $(awk -F'|' '!/^#/ && NF {print $4}' "${LIST}") > SHA256SUMS
)

echo "Done. Real tars are local only — do not commit them."
echo "Load with: artifacts/scripts/load-images.sh"
